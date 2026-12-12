import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:lume/services/audio_output.dart';
import 'package:win32/win32.dart';

/// The Windows default playback device (the one Settings › Sound shows),
/// read through the Core Audio API. Returns null if it can't be read.
///
/// The id is the endpoint id, the same string mpv puts after `wasapi/`.
AudioOutput? windowsDefaultOutput() {
  // The Flutter runner already set up COM on this thread; this only
  // matters if it didn't.
  final init = CoInitializeEx(COINIT_APARTMENTTHREADED);
  IMMDeviceEnumerator? enumerator;
  IMMDevice? device;
  IPropertyStore? store;
  final key = calloc<PROPERTYKEY>()..ref = PKEY_Device_FriendlyName;
  try {
    enumerator = createInstance<IMMDeviceEnumerator>(MMDeviceEnumerator);
    device = enumerator.getDefaultAudioEndpoint(eRender, eConsole);
    if (device == null) return null;
    final idPtr = device.getId();
    final id = idPtr.toDartString();
    CoTaskMemFree(idPtr);
    var label = id;
    store = device.openPropertyStore(STGM_READ);
    if (store != null) {
      final value = store.getValue(key);
      if (value.ref.vt == VT_LPWSTR) {
        label = value.ref.pwszVal.toDartString();
      }
      PropVariantClear(value);
      calloc.free(value);
    }
    return AudioOutput(id, label);
  } on Object {
    return null;
  } finally {
    store?.release();
    device?.release();
    enumerator?.release();
    calloc.free(key);
    if (init == S_OK) CoUninitialize();
  }
}
