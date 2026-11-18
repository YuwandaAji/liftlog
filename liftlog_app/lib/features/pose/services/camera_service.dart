import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

/// Pembungkus CameraController (Android, format NV21). Bawaan: kamera depan.
class CameraService {
  CameraController? controller;
  CameraDescription? description;

  bool get isFront => description?.lensDirection == CameraLensDirection.front;

  DeviceOrientation get deviceOrientation =>
      controller?.value.deviceOrientation ?? DeviceOrientation.portraitUp;

  Future<void> open({
    CameraLensDirection prefer = CameraLensDirection.front,
    ResolutionPreset preset = ResolutionPreset.medium,
  }) async {
    final cams = await availableCameras();
    if (cams.isEmpty) throw Exception('Kamera tidak ditemukan.');
    description = cams.firstWhere(
      (c) => c.lensDirection == prefer,
      orElse: () => cams.first,
    );
    final c = CameraController(
      description!,
      preset,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );
    await c.initialize();
    controller = c;
  }

  Future<void> startStream(void Function(CameraImage image) onImage) async =>
      controller?.startImageStream(onImage);

  Future<void> dispose() async {
    final c = controller;
    controller = null;
    if (c == null) return;
    try {
      if (c.value.isStreamingImages) await c.stopImageStream();
    } catch (_) {}
    await c.dispose();
  }
}