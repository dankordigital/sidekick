using System;
using System.Collections.Generic;
using System.Globalization;

namespace SidekickSetup
{
    /// <summary>
    /// The installer in Sidekick's languages (the app's 21). It follows
    /// Windows' display language, or --lang, or the language picked at the
    /// top of the window. Texts are English in the code, wrapped in L.T;
    /// the translations are Strings.g.cs, made by app/tool/installer_i18n.py
    /// from l10n/*.json. A text with no translation shows English.
    /// </summary>
    static class L
    {
        /// <summary>"en", "pl", "zh_Hant"…</summary>
        public static string Code = "en";

        static Dictionary<string, string> table = new Dictionary<string, string>();

        /// <summary>Each language in its own words, in the picker's order.</summary>
        public static readonly (string Code, string Name)[] Languages =
        {
            ("en", "English"),
            ("ar", "العربية"),
            ("cs", "Čeština"),
            ("de", "Deutsch"),
            ("es", "Español"),
            ("fr", "Français"),
            ("hi", "हिन्दी"),
            ("id", "Bahasa Indonesia"),
            ("it", "Italiano"),
            ("ja", "日本語"),
            ("ko", "한국어"),
            ("nl", "Nederlands"),
            ("pl", "Polski"),
            ("pt", "Português"),
            ("ru", "Русский"),
            ("sv", "Svenska"),
            ("tr", "Türkçe"),
            ("uk", "Українська"),
            ("vi", "Tiếng Việt"),
            ("zh", "简体中文"),
            ("zh_Hant", "繁體中文"),
        };

        public static string Name
        {
            get
            {
                foreach (var (code, name) in Languages) if (code == Code) return name;
                return "English";
            }
        }

        /// <summary>[asked] (--lang), else Windows' display language.</summary>
        public static void Init(string asked) => Use(asked ?? FromWindows());

        public static void Use(string code)
        {
            Code = code != null && Strings.Tables.ContainsKey(code) ? code : "en";
            table = Code == "en" ? new Dictionary<string, string>() : Strings.Tables[Code];
        }

        static string FromWindows()
        {
            try
            {
                var culture = CultureInfo.CurrentUICulture;
                var parts = culture.Name.ToLowerInvariant().Split('-');
                var lang = parts[0];
                if (lang == "zh")
                {
                    var hant = Array.IndexOf(parts, "hant") >= 0 || Array.IndexOf(parts, "tw") >= 0 ||
                        Array.IndexOf(parts, "hk") >= 0 || Array.IndexOf(parts, "mo") >= 0;
                    return hant ? "zh_Hant" : "zh";
                }
                return lang;
            }
            catch
            {
                return "en";
            }
        }

        /// <summary>[en] in the chosen language.</summary>
        public static string T(string en) => table.TryGetValue(en, out var t) && t.Length > 0 ? t : en;

        /// <summary>[en] with {0}, {1}… filled in.</summary>
        public static string T(string en, params object[] args)
        {
            try
            {
                return string.Format(T(en), args);
            }
            catch (FormatException)
            {
                return string.Format(en, args);
            }
        }
    }
}
