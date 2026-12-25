import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';

import '../platform/files.dart';
import '../platform/hotspot.dart';
import '../platform/input.dart';
import 'ble_protocol.dart';
import 'crypto.dart';
import 'models.dart';
import 'text_message.dart';
import 'trust.dart';

/// What this device lets paired peers do. Mirrors the toggles in Settings.
class Permissions {
  const Permissions({this.files = true, this.input = true});
  final bool files;
  final bool input;

  Permissions copyWith({bool? files, bool? input}) =>
      Permissions(files: files ?? this.files, input: input ?? this.input);
}

sealed class ServerEvent {}

/// A device wants to pair; show [request.pin] to the user.
class PairRequested extends ServerEvent {
  PairRequested(this.request);
  final PairingRequest request;
}

/// A device scanned our QR code and is pairing with it; no code to show.
class InviteScanned extends ServerEvent {
  InviteScanned(this.device);
  final DeviceInfo device;
}

/// Pairing finished. [device] is how we reach the new peer.
class Paired extends ServerEvent {
  Paired(this.device);
  final PairedDevice device;
}

/// A verification code from a paired Android phone's notifications, to
/// show on this computer.
class PhoneNotification extends ServerEvent {
  PhoneNotification(this.from, {required this.app, required this.title, required this.text, this.code});
  final TrustedPeer from;
  final String app;
  final String title;
  final String text;

  /// The verification code (phones on 4.0 send only that).
  final String? code;
}

/// A paired device pinged this one: play a loud sound, to find it.
class Pinged extends ServerEvent {
  Pinged(this.from);
  final TrustedPeer from;
}

/// A paired device sent text or a link (`/v1/text`). It's never saved as a
/// file: the user is asked to copy it or open the link, even when files
/// from that device are accepted without asking.
class TextReceived extends ServerEvent {
  TextReceived(this.from, this.text);
  final TrustedPeer from;
  final String text;
}

/// This iPhone was asked to join a network it can't join by itself: the
/// user joins [credentials] in Settings → Wi-Fi ([JoinByHand]).
class JoinNetworkByHand extends ServerEvent {
  JoinNetworkByHand(this.credentials);
  final HotspotCredentials credentials;
}

class Unpaired extends ServerEvent {
  Unpaired(this.peerId);
  final String peerId;
}

class FileReceived extends ServerEvent {
  FileReceived(this.from, this.file, this.size, this.security, {this.toReceiveFolder = false, this.screenshot = false});
  final TrustedPeer from;
  final File file;
  final int size;
  final TransferSecurity security;

  /// Sent to this device (into the receive folder), not copied into a
  /// folder someone picked while browsing its files.
  final bool toReceiveFolder;

  /// A screenshot the phone just took, sent by itself (Settings → Send
  /// screenshots to computers).
  final bool screenshot;
}

/// A paired device wants to send files here. Show [offer] and answer it;
/// it closes by itself if the sender gives up or nobody answers in time.
class TransferOffered extends ServerEvent {
  TransferOffered(this.offer);
  final TransferOffer offer;
}

/// A file announced in a [TransferOffer].
class OfferedFile {
  const OfferedFile(this.name, this.size);
  final String name;
  final int size;
}

enum OfferAnswer { accepted, declined, cancelled, timedOut }

/// Files a paired device asked to send. Accepting gives the sender a
/// ticket, and uploads to the receive folder need one.
class TransferOffer {
  TransferOffer({required this.id, required this.from, required this.files});
  final String id;
  final TrustedPeer from;
  final List<OfferedFile> files;

  int get totalBytes => files.fold(0, (sum, f) => sum + f.size);

  final _answer = Completer<OfferAnswer>();
  final _progress = StreamController<int>.broadcast();
  int received = 0;
  int filesReceived = 0;

  /// How it was answered (or why it closed without an answer).
  Future<OfferAnswer> get answer => _answer.future;
  bool get isOpen => !_answer.isCompleted;

  /// Bytes received so far, once accepted. Closes when every file is in.
  Stream<int> get progress => _progress.stream;
  bool get complete => filesReceived >= files.length;

  void accept() => _close(OfferAnswer.accepted);
  void decline() => _close(OfferAnswer.declined);

  /// The sender stopped part-way (Cancel while sending): [progress] closes
  /// without every file in.
  bool stopped = false;

  void _stop() {
    stopped = true;
    if (!_progress.isClosed) _progress.close();
  }

  /// Stopped here, on the receiving device (5.0): the sender hears it on its
  /// next part (`410`) and stops too.
  bool stoppedHere = false;

  /// Drops the half-received files (set by the server once accepted).
  Future<void> Function()? _dropPartials;

  /// Stop while receiving: keeps what's already in, drops the file that was
  /// half-way, and refuses the rest.
  Future<void> stopReceiving() async {
    if (stopped || complete || isOpen) return;
    stoppedHere = true;
    _stop();
    await _dropPartials?.call();
  }

  void _close(OfferAnswer answer) {
    if (!_answer.isCompleted) _answer.complete(answer);
  }

  /// Sizes of the files already in.
  int _doneBytes = 0;

  void _addReceived(int bytes) {
    // Bluetooth counts raw bytes (a little more than the file: headers,
    // encryption), so never past what was announced.
    received = (received + bytes).clamp(0, totalBytes);
    if (!_progress.isClosed) _progress.add(received);
  }

  /// Lets the screenshot tool (tool/ad_frames_test.dart) show a transfer
  /// in progress without one: [bytes] received, or a file finished.
  void debugReceived(int bytes, {bool fileDone = false}) => fileDone ? _fileDone(bytes) : _addReceived(bytes);

  void _fileDone(int size) {
    filesReceived++;
    _doneBytes += size;
    received = _doneBytes.clamp(0, totalBytes);
    if (!_progress.isClosed) _progress.add(received);
    if (complete) _progress.close();
  }
}

class _Ticket {
  _Ticket(this.peerId, this.offer) : expires = DateTime.now().add(const Duration(minutes: 30));
  final String peerId;
  final TransferOffer offer;
  final DateTime expires;
  int uses = 0;
}

/// A file arriving in parts (`/v1/fs/upload/part`).
class _PartUpload {
  _PartUpload({
    required this.peerId,
    required this.name,
    required this.dir,
    required this.total,
    required this.ticket,
    required this.partial,
    required this.toReceiveFolder,
  });
  final String peerId;
  final String name;
  final String dir;
  final bool toReceiveFolder;
  final int total;
  final _Ticket? ticket;
  final File partial;
  int received = 0;
  DateTime touched = DateTime.now();
}

/// A peer tried remote control, but this device can't accept it yet (e.g.
/// the Mac's Accessibility permission is missing).
class InputBlocked extends ServerEvent {
  InputBlocked(this.peer);
  final TrustedPeer peer;
}

/// A peer opened or closed a remote-control session with us.
class RemoteSessionChanged extends ServerEvent {
  RemoteSessionChanged(this.peer, {required this.active});
  final TrustedPeer peer;
  final bool active;
}

/// The HTTP + WebSocket server every Sidekick device runs.
///
/// Unauthenticated routes: `GET /v1/info`, `POST /v1/pair/request`,
/// `POST /v1/pair/confirm`. Everything else needs
/// `Authorization: Bearer <token>` from a paired peer.
class SidekickServer {
  SidekickServer({
    required this.identity,
    required this.self,
    required this.trust,
    required this.files,
    required this.input,
    required this.receiveDir,
    Permissions Function()? permissions,
    DirectLink? link,
    Future<bool> Function()? inputReady,
    bool Function(String peerId)? askBeforeReceiving,
    bool Function()? ringing,
  }) : askBeforeReceiving = askBeforeReceiving ?? ((_) => true),
       ringing = ringing ?? (() => false),
       inputReady = inputReady ?? (() async => input.supported),
       permissions = permissions ?? (() => const Permissions()),
       link = link ?? NoDirectLink();

  /// Our certificate and key: the server only speaks HTTPS.
  final Identity identity;

  /// Our own identity; called on every request so name changes apply live.
  final DeviceInfo Function() self;
  final TrustStore trust;
  final FileService files;
  final InputInjector input;
  final Future<String> Function() receiveDir;
  final Permissions Function() permissions;

  /// Whether we can inject input right now. Re-checks the OS permission, so
  /// granting it takes effect without restarting.
  final Future<bool> Function() inputReady;

  /// Opens or joins a direct Wi-Fi link when a peer asks over Bluetooth.
  final DirectLink link;

  /// Whether files a paired device sends here wait for the user to accept
  /// them (Quick save, and "Always accept from" a device).
  final bool Function(String peerId) askBeforeReceiving;

  /// A ping is ringing here until someone taps Found It: another one is
  /// refused (409), and the device that sent it says so.
  final bool Function() ringing;

  /// How long an offer waits for an answer.
  static const offerTimeout = Duration(seconds: 60);

  /// How long someone has to join a network in Settings ([JoinByHand]).
  static const joinByHandTime = Duration(minutes: 2);

  final Map<String, TransferOffer> _offers = {};
  final Map<String, _Ticket> _tickets = {};

  final _events = StreamController<ServerEvent>.broadcast();
  Stream<ServerEvent> get events => _events.stream;

  final Map<String, PairingRequest> _pending = {};
  final List<DateTime> _pairAsks = [];
  PairingInvite? _invite;
  HttpServer? _server;

  int get port => _server?.port ?? 0;

  Future<void> start({int port = sidekickPort, Object? address}) async {
    _server = await shelf_io.serve(
      handler,
      address ?? InternetAddress.anyIPv4,
      port,
      shared: false,
      securityContext: identity.serverContext(),
    );
    _server!.idleTimeout = const Duration(seconds: 30);
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  /// Cancels a pairing request, e.g. when the user dismisses the PIN dialog.
  void cancelPairing(String deviceId) => _pending.remove(deviceId)?.cancelled = true;

  /// A new QR code invitation (the previous one stops working).
  PairingInvite createInvite() {
    _invite?.cancelled = true;
    return _invite = PairingInvite();
  }

  /// The QR code was closed: nobody can pair with it any more.
  void cancelInvite(PairingInvite invite) {
    invite.cancelled = true;
    if (identical(_invite, invite)) _invite = null;
    for (final request in _pending.values) {
      if (identical(request.invite, invite)) request.cancelled = true;
    }
  }

  /// The request handler, shared by the Wi-Fi (HTTP) server and Bluetooth.
  late final Handler handler = _handler();

  /// Bytes arriving over Bluetooth from a paired device: counted toward the
  /// files it's sending, so the receiving screen moves as they come in.
  void bleReceiving(String peerId, int bytes) {
    final now = DateTime.now();
    for (final t in _tickets.values) {
      if (t.peerId == peerId && now.isBefore(t.expires) && !t.offer.complete) {
        t.offer._addReceived(bytes);
        return;
      }
    }
  }

  /// The pairing key a peer seals its Bluetooth requests with.
  Uint8List? bleKeyFor(String peerId) {
    final peer = trust.byId(peerId);
    return peer == null ? null : base64.decode(peer.key);
  }

  /// Runs a request that arrived over Bluetooth through [handler], so it gets
  /// exactly the same auth, permission checks and behaviour as over Wi-Fi.
  Future<BleResponse> handleBle(BleMessage request) async {
    final h = request.header;
    final query = {for (final e in ((h['query'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};
    final uri = Uri(
      scheme: 'http',
      host: 'bluetooth',
      path: (h['path'] as String?) ?? '/',
      queryParameters: query.isEmpty ? null : query,
    );
    final headers = {
      for (final e in ((h['headers'] as Map?) ?? const {}).entries) '${e.key}'.toLowerCase(): '${e.value}',
      'content-length': '${request.body.length}',
    };
    final response = await handler(
      Request(
        ((h['method'] as String?) ?? 'GET').toUpperCase(),
        uri,
        headers: headers,
        body: request.body,
        context: {'sidekick.transport': 'bluetooth', 'sidekick.sealedBy': ?h['sealedBy'] as String?},
      ),
    );
    final body = BytesBuilder(copy: false);
    await for (final chunk in response.read()) {
      body.add(chunk);
      if (body.length > bleMaxBody) throw StateError('Too large for Bluetooth. Use Wi-Fi for big files.');
    }
    return BleResponse(response.statusCode, {
      for (final e in response.headers.entries)
        if (e.key != 'transfer-encoding') e.key: e.value,
    }, body.takeBytes());
  }

  Handler _handler() {
    final router = Router()
      ..get('/v1/info', (Request r) => _json(self().toJson()))
      ..post('/v1/pair/request', _pairRequest)
      ..post('/v1/pair/start', _pairStart)
      ..post('/v1/pair/confirm', _pairConfirm)
      ..post('/v1/unpair', _authed(_unpair))
      ..post('/v1/ping', _authed(_ping))
      ..post('/v1/text', _authed(_text, (p) => p.files))
      ..post('/v1/notification', _authed(_notification))
      ..post('/v1/screenshot', _authed(_screenshot, (p) => p.files))
      ..get('/v1/fs/roots', _authed(_roots, (p) => p.files))
      ..get('/v1/fs/list', _authed(_list, (p) => p.files))
      ..get('/v1/fs/download', _authed(_download, (p) => p.files))
      ..post('/v1/fs/mkdir', _authed(_mkdir, (p) => p.files))
      ..post('/v1/fs/upload', _authed(_upload, (p) => p.files))
      ..post('/v1/fs/upload/part', _authed(_uploadPart, (p) => p.files))
      ..post('/v1/transfer/offer', _authed(_offer, (p) => p.files))
      ..post('/v1/transfer/cancel', _authed(_cancelOffer, (p) => p.files))
      ..get('/v1/input/status', _authed(_inputStatus, (p) => p.input))
      ..get('/v1/input', _authed(_inputSocket, (p) => p.input))
      ..post('/v1/link/hotspot', _authed(_linkHotspot))
      ..post('/v1/link/join', _authed(_linkJoin))
      ..post('/v1/link/release', _authed(_linkRelease));
    return const Pipeline().addMiddleware(_errors).addHandler(router.call);
  }

  // -------------------------------------------------------------- helpers

  static Response _json(Object body, {int status = 200}) =>
      Response(status, body: jsonEncode(body), headers: {'content-type': 'application/json'});

  static Response _error(int status, String message) => _json({'error': message}, status: status);

  /// A JSON request body, at most [_maxJsonBody] bytes. Read with the limit
  /// as it comes, never whole first: pairing requests come from anyone on
  /// the network, and a giant one mustn't fill this device's memory.
  static const _maxJsonBody = 64 * 1024;

  static Future<Map<String, dynamic>> _body(Request r) async {
    if ((int.tryParse(r.headers['content-length'] ?? '') ?? 0) > _maxJsonBody) {
      throw const FormatException('Body too large');
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in r.read()) {
      bytes.add(chunk);
      if (bytes.length > _maxJsonBody) throw const FormatException('Body too large');
    }
    final text = utf8.decode(bytes.takeBytes(), allowMalformed: true);
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) throw const FormatException('Expected a JSON object');
    return decoded;
  }

  static Handler _errors(Handler inner) => (request) async {
    try {
      return await inner(request);
    } on FormatException catch (e) {
      return _error(400, e.message);
    } on FileSystemException catch (e) {
      return _error(500, e.osError?.message ?? e.message);
    }
  };

  static const _peerKey = 'sidekick.peer';

  /// Wraps [handler] so it only runs for a paired peer that holds the
  /// permission picked by [allowed].
  Handler _authed(Handler handler, [bool Function(Permissions)? allowed]) => (request) {
    final header = request.headers['authorization'] ?? '';
    final token = header.startsWith('Bearer ') ? header.substring(7) : '';
    final peer = token.isEmpty ? null : trust.byToken(token);
    if (peer == null) return _error(401, 'Not paired');
    // Over Bluetooth there's no TLS: paired traffic must be sealed with the
    // key from pairing, by the same peer the token belongs to.
    if (request.context['sidekick.transport'] == 'bluetooth' && request.context['sidekick.sealedBy'] != peer.id) {
      return _error(401, 'Bluetooth requests must be encrypted');
    }
    if (allowed != null && !allowed(permissions())) {
      return _error(403, 'This device has turned that feature off');
    }
    return handler(request.change(context: {_peerKey: peer}));
  };

  static TrustedPeer _peer(Request r) => r.context[_peerKey] as TrustedPeer;

  /// Where a request came from. Not for connections from this device itself:
  /// those were carried here by Apple's direct link (SidekickP2P.swift), and
  /// 127.0.0.1 is no way back to the other device.
  static String? _remoteAddress(Request r) {
    final address = (r.context['shelf.io.connection_info'] as HttpConnectionInfo?)?.remoteAddress;
    return address == null || address.isLoopback ? null : address.address;
  }

  // -------------------------------------------------------------- pairing

  /// Body: `{device, fingerprint, invite?}`. Shows a PIN on this device, or
  /// with `invite: true` (the requester scanned our QR code) uses the QR
  /// code's secret instead. Returns our identity and certificate fingerprint.
  Future<Response> _pairRequest(Request r) async {
    final body = await _body(r);
    final device = DeviceInfo.fromJson(body['device'] as Map<String, dynamic>, address: _remoteAddress(r));
    final fingerprint = body['fingerprint'];
    if (fingerprint is! String || fingerprint.length != 64) {
      return _error(426, 'Update Sidekick on the other device: this version needs encrypted pairing.');
    }
    if (device.id == self().id) return _error(400, "Can't pair with yourself");
    final reply = {'ok': true, 'device': self().toJson(), 'fingerprint': identity.fingerprint};
    // A retry while the code is still on screen keeps the same code, and a
    // noisy network can't stack up dialogs.
    final viaInvite = body['invite'] == true;
    final existing = _pending[device.id];
    if (existing != null &&
        existing.isOpen &&
        existing.fingerprint == fingerprint &&
        (existing.invite != null) == viaInvite) {
      return _json(reply);
    }
    final invite = _invite;
    if (viaInvite && (invite == null || !invite.isOpen)) {
      return _error(410, 'That QR code has expired. Show a new one and scan again.');
    }
    _pending.removeWhere((_, r) => !r.isOpen);
    // Anyone on the network can ask, so asking is limited: at most 3 open at
    // once and 10 new ones a minute (no stream of pairing pop-ups).
    final now = DateTime.now();
    _pairAsks.removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if ((_pending.length >= 3 || _pairAsks.length >= 10) && existing == null) {
      return _error(429, 'Too many pairing requests. Try again in a minute.');
    }
    _pairAsks.add(now);
    existing?.cancelled = true;
    final request = PairingRequest(device, fingerprint: fingerprint, invite: viaInvite ? invite : null);
    _pending[device.id] = request;
    _events.add(viaInvite ? InviteScanned(device) : PairRequested(request));
    return _json(reply);
  }

  /// SPAKE2, our half. Body: `{id, msg}`. Each round uses up one of the
  /// request's attempts, so the PIN can only be guessed online, 5 times.
  Future<Response> _pairStart(Request r) async {
    final body = await _body(r);
    final id = body['id'];
    final msg = body['msg'];
    if (id is! String || msg is! String) return _error(400, 'Missing id or msg');
    final request = _pending[id];
    if (request == null || !request.isOpen) {
      _pending.remove(id);
      return _error(410, 'No open pairing request. Start pairing again.');
    }
    request.attempts++;
    final context = pairingContext(
      idA: request.device.id,
      fingerprintA: request.fingerprint,
      idB: self().id,
      fingerprintB: identity.fingerprint,
    );
    final spake = Spake2(isA: false, pin: request.pin, context: context);
    request
      ..keys = spake.finish(base64.decode(msg))
      ..context = context;
    return _json({'msg': base64.encode(spake.message)});
  }

  /// Body: `{id, confirm, token}`. [confirm] proves the caller derived the
  /// same key (so it knew the PIN and saw our real certificate); `token`,
  /// sealed with that key, is what we use when we talk to *them*. Returns
  /// our proof and the (sealed) token *they* should use with us.
  Future<Response> _pairConfirm(Request r) async {
    final body = await _body(r);
    final id = body['id'];
    final confirm = body['confirm'];
    final sealedToken = body['token'];
    if (id is! String || confirm is! String || sealedToken is! String) {
      return _error(400, 'Missing id, confirm or token');
    }
    final request = _pending[id];
    final keys = request?.keys;
    final context = request?.context;
    // The last allowed attempt still gets its proof checked, so only look at
    // cancel and expiry here.
    if (request == null ||
        keys == null ||
        context == null ||
        request.cancelled ||
        DateTime.now().isAfter(request.expires)) {
      return _error(410, 'No open pairing request. Start pairing again.');
    }
    // One proof per SPAKE2 round.
    request
      ..keys = null
      ..context = null;
    if (!tagsEqual(confirmTag(keys.confirmA, context), confirm)) {
      if (!request.isOpen) _pending.remove(id);
      return _error(403, 'Wrong code');
    }
    final String theirToken;
    try {
      theirToken = utf8.decode(unseal(keys.linkKey, base64.decode(sealedToken), aad: utf8.encode('token A')));
    } on FormatException {
      return _error(403, 'Wrong code');
    }
    if (theirToken.length < 32) return _error(400, 'Token too short');
    _pending.remove(id);
    // A QR code pairs one device.
    final invite = request.invite;
    if (invite != null) {
      invite.used = true;
      if (identical(_invite, invite)) _invite = null;
    }

    final ourToken = newToken();
    final device = request.device;
    final key = base64.encode(keys.linkKey);
    trust.add(
      TrustedPeer(
        id: device.id,
        name: device.name,
        platform: device.platform,
        token: ourToken,
        fingerprint: request.fingerprint,
        key: key,
      ),
    );
    _events.add(
      Paired(
        PairedDevice(
          id: device.id,
          name: device.name,
          platform: device.platform,
          token: theirToken,
          fingerprint: request.fingerprint,
          key: key,
          lastAddress: _remoteAddress(r) ?? device.address,
          lastPort: device.port,
        ),
      ),
    );
    return _json({
      'confirm': confirmTag(keys.confirmB, context),
      'token': base64.encode(sealBytes(keys.linkKey, utf8.encode(ourToken), aad: utf8.encode('token B'))),
      'device': self().toJson(),
    });
  }

  Response _unpair(Request r) {
    final peer = _peer(r);
    trust.remove(peer.id);
    _events.add(Unpaired(peer.id));
    return _json({'ok': true});
  }

  /// A paired phone's notification, to show here (computers only).
  Future<Response> _notification(Request r) async {
    if (self().platform != DevicePlatform.windows && self().platform != DevicePlatform.macos) {
      return _error(404, 'Only computers show phone notifications');
    }
    final body = await _body(r);
    String field(String key, int max) {
      final v = body[key];
      if (v is! String) return '';
      return v.length > max ? v.substring(0, max) : v;
    }

    final title = field('title', 200), text = field('text', 1000);
    if (title.isEmpty && text.isEmpty) return _error(400, 'Empty notification');
    final code = field('code', 12);
    _events.add(
      PhoneNotification(
        _peer(r),
        app: field('app', 80),
        title: title,
        text: text,
        code: RegExp(r'^\d{4,8}$').hasMatch(code) ? code : null,
      ),
    );
    return _json({'ok': true});
  }

  /// A screenshot a paired phone just took: straight into the receive
  /// folder, no Accept needed (the phone owner turned it on).
  Future<Response> _screenshot(Request r) async {
    final length = int.tryParse(r.headers['content-length'] ?? '');
    if (length == null || length > maxScreenshot) return _error(413, 'Screenshot too big');
    final name = sanitizeFileName(r.url.queryParameters['name'] ?? 'Screenshot.png');
    return _save(r, await receiveDir(), name, null, toReceiveFolder: true, screenshot: true);
  }

  /// The biggest screenshot accepted (a 4K PNG is well under it).
  static const maxScreenshot = 40 * 1024 * 1024;

  Response _ping(Request r) {
    if (ringing()) return _error(409, '${self().name} is already being pinged');
    _events.add(Pinged(_peer(r)));
    return _json({'ok': true});
  }

  Future<Response> _text(Request r) async {
    final text = (await _body(r))['text'];
    if (text is! String || text.trim().isEmpty) return _error(400, 'No text');
    if (text.length > maxTextMessage) return _error(413, 'Text too long');
    _events.add(TextReceived(_peer(r), text));
    return _json({'ok': true});
  }

  // -------------------------------------------------------------- direct link

  static bool _overBluetooth(Request r) => r.context['sidekick.transport'] == 'bluetooth';

  /// Opens a hotspot for the asking peer and returns how to join it. Only
  /// over Bluetooth: on a shared network there's no point.
  Future<Response> _linkHotspot(Request r) async {
    if (!_overBluetooth(r)) return _error(400, 'Already on the same network');
    if (!link.canHost) return _error(501, "This device can't open a hotspot");
    try {
      return _json((await link.host()).toJson());
    } on DirectLinkException catch (e) {
      return _error(503, e.message);
    }
  }

  /// Joins the asking peer's hotspot and returns its addresses we reach.
  Future<Response> _linkJoin(Request r) async {
    if (!_overBluetooth(r)) return _error(400, 'Already on the same network');
    if (!link.canJoin) return _error(501, "This device can't join a hotspot");
    final creds = HotspotCredentials.fromJson(await _body(r));
    try {
      return _json({'addresses': await link.join(creds)});
    } on JoinByHand catch (e) {
      // The user joins it in Settings; we answer once they have.
      _events.add(JoinNetworkByHand(e.credentials));
      try {
        return _json({'addresses': await waitForSubnet(creds.addresses, timeout: joinByHandTime)});
      } on DirectLinkException {
        return _error(503, "${creds.ssid} wasn't joined in time.");
      }
    } on DirectLinkException catch (e) {
      return _error(503, e.message);
    }
  }

  /// The peer is done: close our hotspot, or go back to our usual network.
  Future<Response> _linkRelease(Request r) async {
    // Answer first; leaving the network may cut this very connection.
    Timer(const Duration(milliseconds: 300), () {
      unawaited(link.stopHosting());
      unawaited(link.leave());
    });
    return _json({'ok': true});
  }

  // -------------------------------------------------------------- files

  /// Sidekick's own keys, other apps' passwords and the like
  /// ([FileService.canRead]): never shown to another device.
  static Response _offLimits() => _error(403, "Sidekick doesn't share that folder, to keep this device safe.");

  /// Putting a file named [name] into the browsed folder [dir]: refused in
  /// folders whose files run by themselves ([FileService.canWrite]), and for
  /// hidden files (a new `.zshrc` or `.bash_profile` runs in every terminal).
  Response? _refuseWrite(String dir, String name) {
    if (!files.canWrite(dir)) return _offLimits();
    if (sanitizeFileName(name).startsWith('.')) return _error(400, "Sidekick doesn't put hidden files on this device.");
    return null;
  }

  Future<Response> _roots(Request r) async => _json((await files.roots()).map((e) => e.toJson()).toList());

  Future<Response> _list(Request r) async {
    final path = r.url.queryParameters['path'];
    if (path == null || path.isEmpty) return _error(400, 'Missing path');
    if (!files.canRead(path)) return _offLimits();
    if (!await Directory(path).exists()) return _error(404, 'Folder not found');
    return _json((await files.list(path)).map((e) => e.toJson()).toList());
  }

  /// `POST /v1/fs/mkdir`, body `{path, name}`: a new folder [name] in the
  /// folder [path] (Browse files → New folder).
  Future<Response> _mkdir(Request r) async {
    final body = await _body(r);
    final parent = body['path'], name = body['name'];
    if (parent is! String || parent.isEmpty || name is! String) return _error(400, 'Missing path or name');
    final clean = name.trim();
    if (clean.isEmpty || clean == '.' || clean == '..' || clean.contains(RegExp(r'[/\\:*?"<>|]'))) {
      return _error(400, 'Not a folder name');
    }
    if (!files.canWrite(parent)) return _offLimits();
    if (!await Directory(parent).exists()) return _error(404, 'Folder not found');
    final dir = Directory(p.join(parent, clean));
    if (await dir.exists()) return _error(409, 'That folder already exists');
    await dir.create();
    return _json({'path': dir.path});
  }

  Future<Response> _download(Request r) async {
    final path = r.url.queryParameters['path'];
    if (path == null || path.isEmpty) return _error(400, 'Missing path');
    if (!files.canRead(path)) return _offLimits();
    final file = File(path);
    if (!await file.exists()) return _error(404, 'File not found');
    final length = await file.length();
    final name = p.basename(path);
    // `offset` (3.0): the rest of a download that was cut off. The answer
    // says where it starts, so a client never appends to the wrong place.
    final offset = (int.tryParse(r.url.queryParameters['offset'] ?? '') ?? 0).clamp(0, length);
    return Response.ok(
      file.openRead(offset),
      headers: {
        'content-type': lookupMimeType(path) ?? 'application/octet-stream',
        'content-length': '${length - offset}',
        'content-disposition': "attachment; filename*=UTF-8''${Uri.encodeComponent(name)}",
        'x-sidekick-offset': '$offset',
        'x-sidekick-size': '$length',
      },
    );
  }

  /// `POST /v1/transfer/offer`, body `{id, files: [{name, size}]}`: asks
  /// the user here to accept files, and waits (up to [offerTimeout]) for
  /// the answer: `{accepted, ticket?, answer}`. Uploads to the receive
  /// folder then carry the ticket.
  Future<Response> _offer(Request r) async {
    final body = await _body(r);
    final id = body['id'];
    final list = body['files'];
    if (id is! String || id.isEmpty || id.length > 64 || list is! List || list.isEmpty || list.length > 1000) {
      return _error(400, 'Bad offer');
    }
    final files = [
      for (final f in list.whereType<Map>())
        OfferedFile(sanitizeFileName('${f['name'] ?? 'file'}'), (f['size'] as num?)?.toInt() ?? 0),
    ];
    final peer = _peer(r);
    _offers.removeWhere((_, o) => !o.isOpen);
    if (_offers.values.where((o) => o.from.id == peer.id).length >= 3) {
      return _error(429, 'Too many offers waiting. Try again in a minute.');
    }
    final offer = TransferOffer(id: id, from: peer, files: files);
    if (askBeforeReceiving(peer.id)) {
      _offers[id] = offer;
      _events.add(TransferOffered(offer));
      Timer(offerTimeout, () => offer._close(OfferAnswer.timedOut));
    } else {
      offer.accept();
    }
    final answer = await offer.answer;
    _offers.remove(id);
    if (answer != OfferAnswer.accepted) return _json({'accepted': false, 'answer': answer.name});
    _tickets.removeWhere((_, t) => DateTime.now().isAfter(t.expires));
    final ticket = newToken();
    _tickets[ticket] = _Ticket(peer.id, offer);
    offer._dropPartials = () => _dropPartialsOf(offer);
    return _json({'accepted': true, 'answer': answer.name, 'ticket': ticket});
  }

  /// `POST /v1/transfer/cancel`, body `{id}`: the sender stopped waiting.
  Future<Response> _cancelOffer(Request r) async {
    final id = (await _body(r))['id'];
    final offer = _offers[id] ?? _tickets.values.map((t) => t.offer).where((o) => o.id == id).firstOrNull;
    if (offer == null || offer.from.id != _peer(r).id) return _json({'ok': true});
    if (offer.isOpen) {
      offer._close(OfferAnswer.cancelled);
    } else if (!offer.complete) {
      // Already accepted and on its way: stop taking it, and drop the halves.
      _tickets.removeWhere((_, t) => t.offer == offer);
      await _dropPartialsOf(offer);
      offer._stop();
    }
    return _json({'ok': true});
  }

  Future<void> _dropPartialsOf(TransferOffer offer) async {
    for (final e in _partUploads.entries.where((e) => e.value.ticket?.offer == offer).toList()) {
      _partUploads.remove(e.key);
      await e.value.partial.delete().catchError((_) => e.value.partial);
    }
  }

  /// What a sender hears when the receiving device pressed Stop.
  Response _stoppedHere() => _error(410, '${self().name} stopped receiving');

  /// Files sent to the receive folder need a ticket from an accepted offer
  /// (a paired device browsing a folder already has full file access). Uses
  /// up one of the ticket's files.
  (_Ticket?, Response?) _takeTicket(Request r, String? dirParam) {
    if (dirParam != null && dirParam.isNotEmpty) return (null, null);
    var ticket = _tickets[r.url.queryParameters['ticket'] ?? ''];
    if (ticket != null && ticket.offer.stoppedHere) return (null, _stoppedHere());
    final valid =
        ticket != null &&
        ticket.peerId == _peer(r).id &&
        DateTime.now().isBefore(ticket.expires) &&
        ticket.uses < ticket.offer.files.length;
    if (!valid) {
      if (askBeforeReceiving(_peer(r).id)) {
        return (
          null,
          _error(403, '${self().name} asks before receiving files. Update Sidekick on this device and send again.'),
        );
      }
      ticket = null;
    }
    ticket?.uses++;
    return (ticket, null);
  }

  /// The biggest part [_uploadPart] takes.
  static const maxUploadPart = 16 * 1024 * 1024;

  /// Uploads arriving in parts (see [_uploadPart]), by upload id.
  final Map<String, _PartUpload> _partUploads = {};

  /// Part uploads finished in the last 10 minutes, by upload id.
  final Map<String, ({String peerId, String path, int size, DateTime at})> _finishedUploads = {};

  /// `POST /v1/fs/upload/part?name=…&upload=<id>&offset=<n>&total=<n>[&dir=…][&ticket=…]`,
  /// one piece of a file. Bluetooth sends files this way: each part is
  /// sealed and checked on its own, so one damaged packet costs a resend of
  /// that part instead of the whole file. Parts must come in order; a part
  /// that was already stored (a retry) is simply acknowledged. Answers
  /// `{received}` until the last part, then `{path, size}`.
  ///
  /// Since 3.0 files go this way over Wi-Fi too, in bigger parts: if the
  /// connection drops, the sender asks again and carries on from
  /// `received` instead of starting over.
  Future<Response> _uploadPart(Request r) async {
    final q = r.url.queryParameters;
    final id = q['upload'] ?? '';
    final offset = int.tryParse(q['offset'] ?? '');
    final total = int.tryParse(q['total'] ?? '');
    if (id.isEmpty || id.length > 64 || offset == null || offset < 0 || total == null || total < 0) {
      return _error(400, 'Bad upload part');
    }
    // Parts are held in memory until written: keep them small.
    if ((int.tryParse(r.headers['content-length'] ?? '') ?? 0) > maxUploadPart) {
      return _error(413, 'Upload part too big');
    }
    // Counted as it comes too: a request without a length can't send more.
    final parts = BytesBuilder(copy: false);
    await for (final chunk in r.read()) {
      parts.add(chunk);
      if (parts.length > maxUploadPart) return _error(413, 'Upload part too big');
    }
    final body = parts.takeBytes();

    // Uploads nobody finished within 10 minutes are dropped.
    final now = DateTime.now();
    for (final stale in _partUploads.entries.where((e) => now.difference(e.value.touched).inMinutes >= 10).toList()) {
      _partUploads.remove(stale.key);
      stale.value.ticket?.offer._fileDone(0);
      await stale.value.partial.delete().catchError((_) => stale.value.partial);
    }

    // Already finished, but the sender didn't hear (the connection dropped
    // just then): tell it again rather than starting a second copy.
    _finishedUploads.removeWhere((_, f) => now.difference(f.at).inMinutes >= 10);
    final finished = _finishedUploads[id];
    if (finished != null && finished.peerId == _peer(r).id) {
      return _json({'path': finished.path, 'size': finished.size, 'received': finished.size});
    }

    var up = _partUploads[id];
    if (up != null && up.peerId != _peer(r).id) return _error(403, 'Not your upload');
    if ((up?.ticket ?? _tickets[q['ticket'] ?? ''])?.offer.stoppedHere ?? false) return _stoppedHere();
    if (up == null) {
      if (offset != 0) return _error(409, 'The transfer was interrupted. Send it again.');
      final dirParam = q['dir'];
      final dir = (dirParam == null || dirParam.isEmpty) ? await receiveDir() : dirParam;
      if (dirParam != null && dirParam.isNotEmpty) {
        final refused = _refuseWrite(dirParam, q['name'] ?? '');
        if (refused != null) return refused;
        if (!await Directory(dir).exists()) return _error(404, 'Folder not found');
      }
      final (ticket, refusal) = _takeTicket(r, dirParam);
      if (refusal != null) return refusal;
      await Directory(dir).create(recursive: true);
      final name = sanitizeFileName(q['name'] ?? 'file');
      up = _partUploads[id] = _PartUpload(
        peerId: _peer(r).id,
        name: name,
        dir: dir,
        total: total,
        ticket: ticket,
        partial: File(p.join(dir, '.$name.${newToken().substring(0, 8)}.sidekick-part')),
        toReceiveFolder: dirParam == null || dirParam.isEmpty,
      );
      await up.partial.writeAsBytes(const [], flush: true);
    }
    up.touched = now;

    // In order: a retry of a stored part, or a gap, just reports where we are.
    if (offset == up.received && body.isNotEmpty) {
      if (up.received + body.length > up.total) {
        await _dropPartUpload(id, up);
        return _error(400, 'More data than announced');
      }
      try {
        await up.partial.writeAsBytes(body, mode: FileMode.append);
      } catch (e) {
        await _dropPartUpload(id, up);
        rethrow;
      }
      up.received += body.length;
      // Over Bluetooth, [bleReceiving] already counted it on arrival.
      if (!_overBluetooth(r)) up.ticket?.offer._addReceived(body.length);
    }
    if (up.received < up.total) return _json({'received': up.received});

    _partUploads.remove(id);
    final saved = await up.partial.rename((await uniqueFile(up.dir, up.name)).path);
    final security = _overBluetooth(r)
        ? const TransferSecurity.bluetooth()
        : TransferSecurity.wifi(certificate: _peer(r).fingerprint);
    up.ticket?.offer._fileDone(up.total);
    _finishedUploads[id] = (peerId: up.peerId, path: saved.path, size: up.total, at: now);
    _events.add(FileReceived(_peer(r), saved, up.total, security, toReceiveFolder: up.toReceiveFolder));
    return _json({'path': saved.path, 'size': up.total, 'received': up.total});
  }

  Future<void> _dropPartUpload(String id, _PartUpload up) async {
    _partUploads.remove(id);
    up.ticket?.offer._fileDone(0);
    if (await up.partial.exists()) await up.partial.delete();
  }

  /// `POST /v1/fs/upload?name=photo.jpg[&dir=C:\Users\me\Desktop]`, raw bytes
  /// in the body. Without `dir` the file lands in the receive folder.
  Future<Response> _upload(Request r) async {
    final name = sanitizeFileName(r.url.queryParameters['name'] ?? 'file');
    final dirParam = r.url.queryParameters['dir'];
    final dir = (dirParam == null || dirParam.isEmpty) ? await receiveDir() : dirParam;
    if (dirParam != null && dirParam.isNotEmpty) {
      final refused = _refuseWrite(dirParam, r.url.queryParameters['name'] ?? '');
      if (refused != null) return refused;
      if (!await Directory(dir).exists()) return _error(404, 'Folder not found');
    }
    final (ticket, refusal) = _takeTicket(r, dirParam);
    if (refusal != null) return refusal;
    return _save(r, dir, name, ticket, toReceiveFolder: dirParam == null || dirParam.isEmpty);
  }

  /// Writes an upload's body into [dir] as [name] (or a free variant).
  Future<Response> _save(
    Request r,
    String dir,
    String name,
    _Ticket? ticket, {
    required bool toReceiveFolder,
    bool screenshot = false,
  }) async {
    await Directory(dir).create(recursive: true);

    // Write to a temporary name, then rename, so a half-sent file never
    // looks complete.
    final partial = File(p.join(dir, '.$name.${newToken().substring(0, 8)}.sidekick-part'));
    var size = 0;
    final sink = partial.openWrite();
    try {
      await sink.addStream(
        r.read().map((chunk) {
          size += chunk.length;
          if (ticket?.offer.stoppedHere ?? false) throw const FileSystemException('Stopped');
          // Over Bluetooth, [bleReceiving] already counted it on arrival.
          if (!_overBluetooth(r)) ticket?.offer._addReceived(chunk.length);
          return chunk;
        }),
      );
      await sink.close();
      final expected = int.tryParse(r.headers['content-length'] ?? '');
      if (expected != null && expected != size) throw const FileSystemException('Upload was cut off');
      final saved = await partial.rename((await uniqueFile(dir, name)).path);
      // Over Bluetooth, _authed only lets sealed requests through; everything
      // else arrived over this TLS-only server.
      final security = _overBluetooth(r)
          ? const TransferSecurity.bluetooth()
          : TransferSecurity.wifi(certificate: _peer(r).fingerprint);
      ticket?.offer._fileDone(size);
      _events.add(
        FileReceived(_peer(r), saved, size, security, toReceiveFolder: toReceiveFolder, screenshot: screenshot),
      );
      return _json({'path': saved.path, 'size': size});
    } catch (_) {
      // Counts as finished, so the receiving screen doesn't wait for it.
      ticket?.offer._fileDone(0);
      await sink.close().catchError((_) {});
      if (await partial.exists()) await partial.delete();
      if (ticket?.offer.stoppedHere ?? false) return _stoppedHere();
      rethrow;
    }
  }

  // -------------------------------------------------------------- input

  /// Checked before opening the input socket, so the controlling device can
  /// say *why* remote control doesn't work instead of a generic failure.
  Future<Response> _inputStatus(Request r) async {
    if (await inputReady()) return _json({'ok': true});
    _events.add(InputBlocked(_peer(r)));
    final me = self();
    final where = switch (me.platform) {
      DevicePlatform.macos => 'Settings → Accessibility',
      DevicePlatform.android => 'Settings → Remote control (Accessibility)',
      _ => 'Settings',
    };
    return _error(503, "${me.name} hasn't allowed remote control yet. On ${me.name}, open Sidekick → $where.");
  }

  FutureOr<Response> _inputSocket(Request r) async {
    if (!await inputReady()) return _error(503, "This device hasn't allowed remote control yet.");
    final peer = _peer(r);
    return webSocketHandler((channel, _) {
      _events.add(RemoteSessionChanged(peer, active: true));
      channel.stream.listen(
        (data) {
          // Stop obeying the moment the peer is unpaired.
          if (trust.byId(peer.id)?.token != peer.token) {
            channel.sink.close();
            return;
          }
          if (data is! String) return;
          try {
            final msg = jsonDecode(data);
            if (msg is Map<String, dynamic>) handleInputMessage(input, msg);
          } catch (_) {
            // Ignore malformed messages.
          }
        },
        onDone: () => _events.add(RemoteSessionChanged(peer, active: false)),
        cancelOnError: true,
      );
    }, pingInterval: const Duration(seconds: 10))(r);
  }
}
