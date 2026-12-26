package dev.sidekick.sidekick

import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.ResolveInfo
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import java.io.File
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The phone's gallery, whoever made it: opening photos in it, and picking
 * photos to send. Every maker ships its own app, few of them announce
 * themselves as "the gallery" (CATEGORY_APP_GALLERY), and asking Android in
 * the wrong way ends in the Files app. So Sidekick asks which apps can show a
 * photo, and takes the user's default, else the maker's own gallery.
 */
object Galleries {
    /** The makers' galleries by name, for phones where asking isn't enough. The manifest's <queries> lists the same. */
    private val known = listOf(
        "com.nothing.gallery", // Nothing, CMF
        "com.sec.android.gallery3d", // Samsung
        "com.miui.gallery", // Xiaomi, Redmi, POCO
        "com.coloros.gallery3d", // OPPO, realme, newer OnePlus
        "com.oneplus.gallery", // older OnePlus
        "com.vivo.gallery", // vivo, iQOO
        "com.hihonor.photos", // Honor
        "com.huawei.photos", // Huawei
        "com.motorola.gallery", // Motorola
        "com.sonyericsson.album", // Sony
        "com.asus.gallery", // ASUS
        "com.gallery20", // TECNO, Infinix, itel
        "com.android.gallery3d", // plain Android, and several smaller makers
        "com.google.android.apps.photos", // Pixel, and phones without their own
        "com.google.android.apps.photosgo",
    )
    private val sounds = Regex("gallery|album|photo", RegexOption.IGNORE_CASE)

    /** File managers: many play videos too ("Files by Google"), and may even be the default for them. */
    private val files = Regex("documentsui|nbu\\.files|myfiles|filemanager|fileexplorer|file\\.explorer", RegexOption.IGNORE_CASE)

    private fun viewing(mime: String) = Intent(Intent.ACTION_VIEW)
        .addCategory(Intent.CATEGORY_DEFAULT)
        .setDataAndType(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, mime)

    /** The gallery to use for [intent], or null to let Android ask. */
    private fun choose(context: Context, intent: Intent): String? {
        val pm = context.packageManager
        val apps = pm.queryIntentActivities(intent, 0).filter {
            val name = it.activityInfo.packageName
            // Never a Files app: that's what this is here to avoid.
            name != context.packageName && !files.containsMatchIn(name)
        }
        fun ResolveInfo.name() = activityInfo.packageName
        // A video opens where photos do, when that gallery plays it: it was saved next to them.
        if (intent.type?.startsWith("video/") == true) {
            val photos = choose(context, viewing("image/*"))
            if (photos != null && apps.any { it.name() == photos }) return photos
        }
        // The user's own choice ("Always") wins; with none, this is Android's chooser, which isn't in the list.
        val default = pm.resolveActivity(intent, android.content.pm.PackageManager.MATCH_DEFAULT_ONLY)?.name()
        if (default != null && apps.any { it.name() == default }) return default
        val system = ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP
        val makers = apps.firstOrNull {
            it.activityInfo.applicationInfo.flags and system != 0 &&
                !it.name().startsWith("com.google.") && sounds.containsMatchIn(it.name())
        }
        if (makers != null) return makers.name()
        return known.firstOrNull { k -> apps.any { it.name() == k } }
            ?: apps.firstOrNull { sounds.containsMatchIn(it.name()) }?.name()
    }

    /**
     * Opens the photo or video at [uri] in the gallery. Without one (an older
     * entry in Chat), finds what Sidekick saved as [name]. When it's gone, or
     * no app takes it, the gallery itself.
     */
    fun open(activity: Activity, uri: String?, name: String?) {
        val item = uri?.takeIf { it.isNotEmpty() }?.let(Uri::parse)?.takeIf { exists(activity, it) }
            ?: name?.let { find(activity, it) }
        if (item != null) {
            val mime = activity.contentResolver.getType(item) ?: "image/*"
            val view = Intent(Intent.ACTION_VIEW).setDataAndType(item, mime)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            val app = choose(activity, view)
            if (app != null && start(activity, Intent(view).setPackage(app))) return
            if (start(activity, view)) return
        }
        val pm = activity.packageManager
        val apps = listOfNotNull(choose(activity, viewing("image/*"))) + known
        for (app in apps) {
            val launch = pm.getLaunchIntentForPackage(app) ?: continue
            if (start(activity, launch)) return
        }
        if (start(activity, Intent.makeMainSelectorActivity(Intent.ACTION_MAIN, Intent.CATEGORY_APP_GALLERY))) return
        if (start(activity, viewing("vnd.android.cursor.dir/image"))) return
        throw IOException("no gallery app")
    }

    private fun start(activity: Activity, intent: Intent): Boolean = try {
        activity.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        // Not there, not for other apps, or it refused: try the next one.
        false
    }

    private fun exists(context: Context, uri: Uri): Boolean = try {
        context.contentResolver.query(uri, arrayOf(MediaStore.MediaColumns._ID), null, null, null)
            ?.use { it.moveToFirst() } ?: false
    } catch (e: Exception) {
        false
    }

    /** What Sidekick put in Pictures/Sidekick or Movies/Sidekick as [name] (an app always sees its own). */
    private fun find(context: Context, name: String): Uri? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        for (collection in listOf(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, MediaStore.Video.Media.EXTERNAL_CONTENT_URI)) {
            try {
                context.contentResolver.query(
                    collection,
                    arrayOf(MediaStore.MediaColumns._ID),
                    "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ?",
                    arrayOf(name, "%/Sidekick/"),
                    "${MediaStore.MediaColumns.DATE_ADDED} DESC",
                )?.use { if (it.moveToFirst()) return ContentUris.withAppendedId(collection, it.getLong(0)) }
            } catch (e: Exception) {
                // The gallery itself opens instead.
            }
        }
        return null
    }

    // ------------------------------------------------------------- picking

    const val REQUEST_PICK = 21
    private const val MOST = 100

    /** Waiting for the picker. Not in the activity: Android may make a new one meanwhile. */
    private var picked: ((List<String>?, String?) -> Unit)? = null

    /**
     * Android's own photo picker: a grid of the phone's photos, videos and
     * albums, the same on every make, and no permission needed. Phones too
     * old for it use the gallery's own. [done] gets the files (copies
     * Sidekick can read), or why not.
     */
    fun pick(activity: Activity, done: (List<String>?, String?) -> Unit) {
        picked?.invoke(emptyList(), null)
        picked = done
        for (intent in pickers()) {
            try {
                activity.startActivityForResult(intent, REQUEST_PICK)
                return
            } catch (e: Exception) {
                // Not on this phone: the next one.
            }
        }
        picked = null
        done(null, "no photo picker")
    }

    private fun pickers(): List<Intent> {
        val media = arrayOf("image/*", "video/*")
        val here = Build.VERSION.SDK_INT >= 33 ||
            (Build.VERSION.SDK_INT >= 30 && SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2)
        return listOfNotNull(
            if (here) {
                Intent("android.provider.action.PICK_IMAGES").putExtra("android.provider.extra.PICK_IMAGES_MAX", MOST)
            } else {
                null
            },
            // The same picker, brought to older phones by Google Play services.
            Intent("com.google.android.gms.provider.action.PICK_IMAGES")
                .putExtra("com.google.android.gms.provider.extra.PICK_IMAGES_MAX", MOST),
            Intent(Intent.ACTION_PICK, MediaStore.Images.Media.EXTERNAL_CONTENT_URI)
                .setType("*/*").putExtra(Intent.EXTRA_MIME_TYPES, media).putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true),
        )
    }

    fun onResult(activity: Activity, resultCode: Int, data: Intent?) {
        val done = picked ?: return
        picked = null
        val uris = LinkedHashSet<Uri>()
        if (resultCode == Activity.RESULT_OK && data != null) {
            data.clipData?.let { c -> for (i in 0 until c.itemCount) c.getItemAt(i).uri?.let(uris::add) }
            data.data?.let(uris::add)
        }
        if (uris.isEmpty()) return done(emptyList(), null)
        val app = activity.applicationContext
        val main = Handler(Looper.getMainLooper())
        // On a worker thread: videos can be big.
        Thread {
            try {
                val root = File(app.cacheDir, "picked")
                val old = System.currentTimeMillis() - 24 * 60 * 60 * 1000L
                root.listFiles()?.filter { it.lastModified() < old }?.forEach { it.deleteRecursively() }
                val dir = File(root, System.currentTimeMillis().toString()).apply { mkdirs() }
                val files = uris.map { copy(app, it, dir).absolutePath }
                main.post { done(files, null) }
            } catch (e: Exception) {
                main.post { done(null, e.message ?: "couldn't read the photos") }
            }
        }.start()
    }

    private fun copy(context: Context, uri: Uri, dir: File): File {
        val name = nameOf(context, uri)
        var to = File(dir, name)
        var n = 1
        while (to.exists()) to = File(dir, "${File(name).nameWithoutExtension} (${n++}).${File(name).extension}")
        val from = context.contentResolver.openInputStream(uri) ?: throw IOException("couldn't read $name")
        from.use { i -> to.outputStream().use { i.copyTo(it) } }
        return to
    }

    /** The photo's own name. The picker only gives numbers ("1000012345.jpg"): then when it was taken. */
    private fun nameOf(context: Context, uri: Uri): String {
        var name: String? = null
        var taken = 0L
        try {
            context.contentResolver.query(uri, null, null, null, null)?.use {
                if (it.moveToFirst()) {
                    val n = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (n >= 0) name = it.getString(n)
                    val t = it.getColumnIndex("date_taken").takeIf { i -> i >= 0 } ?: it.getColumnIndex("datetaken")
                    if (t >= 0) taken = it.getLong(t)
                }
            }
        } catch (e: Exception) {
            // Named below.
        }
        val mime = context.contentResolver.getType(uri) ?: "image/jpeg"
        val clean = name?.substringAfterLast('/')?.trim().orEmpty()
        val dot = clean.substringAfterLast('.', "")
        val ext = dot.ifEmpty { MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) ?: "jpg" }
        val base = clean.removeSuffix(".$dot")
        if (base.isNotEmpty() && !base.startsWith(".") && !base.all(Char::isDigit)) return "$base.$ext"
        val at = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date(if (taken > 0) taken else System.currentTimeMillis()))
        return (if (mime.startsWith("video/")) "VID_" else "IMG_") + "$at.$ext"
    }
}
