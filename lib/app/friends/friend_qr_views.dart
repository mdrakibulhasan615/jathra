// T-051 Own QR sheet and scan screen. The camera runs only while the scan screen is open and in front.
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../design/design.dart';
import '../safe_error.dart';
import 'friend_qr.dart';

Future<void> showMyQr(BuildContext context, String username) => showGlassSheet<void>(
      context,
      title: 'My QR code',
      builder: (_) => SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(Gap.x10 + Gap.x1), // quiet zone: 4 modules even for short names
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(Corners.md)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220, maxHeight: 220),
                child: Semantics(
                  image: true,
                  label: 'QR code for @$username',
                  excludeSemantics: true,
                  child: QrImageView(
                    data: friendQrPayload(username),
                    padding: EdgeInsets.zero,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Palette.bg),
                    dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Palette.bg),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Gap.x4),
            Text('@$username', style: TextStyles.pageTitle, textAlign: TextAlign.center),
            const SizedBox(height: Gap.x2),
            Text(
              'A friend scans this code in Jathra to send you a request.',
              style: TextStyles.bodySm.copyWith(color: Palette.ink2),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );

/// Pops with the scanned username (once), or null.
class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  // Started and stopped here, not by the preview widget.
  final _camera = MobileScannerController(autoStart: false, formats: const [BarcodeFormat.qrCode]);
  late final StreamSubscription<BarcodeCapture> _codes;
  late final AppLifecycleListener _lifecycle;
  bool _handled = false, _invalid = false, _wasHidden = false;

  @override
  void initState() {
    super.initState();
    _codes = _camera.barcodes.listen(_onCode, onError: (Object e) => debugPrint('QR frame: ${safeError(e)}'));
    _lifecycle = AppLifecycleListener(
      onInactive: () => unawaited(_camera.stop()),
      onHide: () => _wasHidden = true,
      onResume: _resume,
    );
    unawaited(_start());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(_codes.cancel());
    unawaited(_camera.dispose());
    super.dispose();
  }

  Future<void> _start() async {
    try {
      // Camera errors, permission denial included, land in value.error.
      await _camera.start();
    } catch (e) {
      debugPrint('QR camera: ${safeError(e)}');
    }
  }

  void _resume() {
    final hidden = _wasHidden;
    _wasHidden = false;
    final v = _camera.value;
    if (_handled || v.isRunning || v.isStarting) return;
    // The permission dialog also pauses and resumes: ask again only after the app was away (Settings).
    if (v.error?.errorCode == MobileScannerErrorCode.permissionDenied && !hidden) return;
    unawaited(_start());
  }

  void _onCode(BarcodeCapture capture) {
    if (_handled || !mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    for (final code in capture.barcodes) {
      final name = parseFriendQr(code.rawValue);
      if (name == null) continue;
      _handled = true;
      unawaited(_camera.stop());
      Navigator.of(context).pop(name);
      return;
    }
    if (!_invalid && capture.barcodes.isNotEmpty) setState(() => _invalid = true);
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
        title: 'Scan QR code',
        scroll: false,
        body: ValueListenableBuilder<MobileScannerState>(
          valueListenable: _camera,
          builder: (context, value, _) {
            final error = value.error;
            if (error != null) return _failed(error.errorCode == MobileScannerErrorCode.permissionDenied);
            return LayoutBuilder(
              builder: (context, c) => Column(
                children: [
                  Expanded(child: _preview(value.isRunning)),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: c.maxHeight * 0.4),
                    child: SingleChildScrollView(padding: const EdgeInsets.only(top: Gap.x4), child: _hint()),
                  ),
                ],
              ),
            );
          },
        ),
      );

  Widget _preview(bool running) => ClipRRect(
        borderRadius: BorderRadius.circular(Corners.lg),
        child: LayoutBuilder(
          builder: (context, c) => Stack(
            fit: StackFit.expand,
            children: [
              Semantics(label: 'Camera view', image: true, child: MobileScanner(controller: _camera)),
              Center(
                child: Container(
                  width: math.min(280, c.biggest.shortestSide * 0.7),
                  height: math.min(280, c.biggest.shortestSide * 0.7),
                  decoration: BoxDecoration(
                    border: Border.all(color: Palette.ink, width: Line.focus),
                    borderRadius: BorderRadius.circular(Corners.md),
                  ),
                ),
              ),
              if (!running)
                Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Text('Starting camera…', style: TextStyles.body.copyWith(color: Palette.ink2)),
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _hint() {
    final style = TextStyles.body.copyWith(color: Palette.ink2);
    if (!_invalid) return Text('Point the camera at a friend\'s Jathra QR code.', style: style, textAlign: TextAlign.center);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Ph.warningCircle, size: IconSize.scaled(context, IconSize.md), color: Palette.ink),
          const SizedBox(width: Gap.x2),
          Expanded(child: Text('This is not a Jathra friend code.', style: TextStyles.body)),
        ],
      ),
    );
  }

  Widget _failed(bool denied) => Center(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(denied ? Ph.eyeSlash : Ph.warning, size: IconSize.scaled(context, IconSize.lg), color: Palette.ink2),
              const SizedBox(height: Gap.x4),
              Semantics(
                liveRegion: true,
                header: true,
                child: Text(denied ? 'Camera access is off' : 'Camera did not start',
                    style: TextStyles.headline, textAlign: TextAlign.center),
              ),
              const SizedBox(height: Gap.x2),
              Text(
                denied
                    ? 'Allow camera access to scan. If Android does not ask again, open Settings, Apps, Jathra, Permissions.'
                    : 'Close other camera apps and try again.',
                style: TextStyles.body.copyWith(color: Palette.ink2),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Gap.x6),
              AppButton(
                label: 'Try again',
                variant: AppButtonVariant.secondary,
                fullWidth: true,
                onPressed: () => unawaited(_start()),
              ),
              AppButton(
                label: 'Type a username instead',
                variant: AppButtonVariant.text,
                fullWidth: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      );
}
