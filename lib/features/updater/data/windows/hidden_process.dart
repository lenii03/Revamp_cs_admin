import 'dart:ffi';
import 'dart:io';

const _heapZeroMemory = 0x00000008;
const _startfUseShowWindow = 0x00000001;
const _swHide = 0;
const _createNewProcessGroup = 0x00000200;
const _createNoWindow = 0x08000000;

final class _StartupInfo extends Struct {
  @Uint32()
  external int cb;
  external Pointer<Uint16> reserved;
  external Pointer<Uint16> desktop;
  external Pointer<Uint16> title;
  @Uint32()
  external int x;
  @Uint32()
  external int y;
  @Uint32()
  external int xSize;
  @Uint32()
  external int ySize;
  @Uint32()
  external int xCountChars;
  @Uint32()
  external int yCountChars;
  @Uint32()
  external int fillAttribute;
  @Uint32()
  external int flags;
  @Uint16()
  external int showWindow;
  @Uint16()
  external int reservedSize;
  external Pointer<Uint8> reserved2;
  @IntPtr()
  external int stdInput;
  @IntPtr()
  external int stdOutput;
  @IntPtr()
  external int stdError;
}

final class _ProcessInformation extends Struct {
  @IntPtr()
  external int process;
  @IntPtr()
  external int thread;
  @Uint32()
  external int processId;
  @Uint32()
  external int threadId;
}

final class _Kernel32 {
  _Kernel32._(DynamicLibrary lib)
    : getProcessHeap = lib
          .lookupFunction<Pointer<Void> Function(), Pointer<Void> Function()>(
            'GetProcessHeap',
          ),
      heapAlloc = lib
          .lookupFunction<
            Pointer<Void> Function(Pointer<Void>, Uint32, IntPtr),
            Pointer<Void> Function(Pointer<Void>, int, int)
          >('HeapAlloc'),
      heapFree = lib
          .lookupFunction<
            Int32 Function(Pointer<Void>, Uint32, Pointer<Void>),
            int Function(Pointer<Void>, int, Pointer<Void>)
          >('HeapFree'),
      closeHandle = lib.lookupFunction<Int32 Function(IntPtr), int Function(int)>(
        'CloseHandle',
      ),
      getLastError = lib.lookupFunction<Uint32 Function(), int Function()>(
        'GetLastError',
      ),
      getCurrentProcess = lib.lookupFunction<IntPtr Function(), int Function()>(
        'GetCurrentProcess',
      ),
      terminateProcess = lib
          .lookupFunction<
            Int32 Function(IntPtr, Uint32),
            int Function(int, int)
          >('TerminateProcess'),
      createProcess = lib
          .lookupFunction<
            Int32 Function(
              Pointer<Uint16>,
              Pointer<Uint16>,
              Pointer<Void>,
              Pointer<Void>,
              Int32,
              Uint32,
              Pointer<Void>,
              Pointer<Uint16>,
              Pointer<_StartupInfo>,
              Pointer<_ProcessInformation>,
            ),
            int Function(
              Pointer<Uint16>,
              Pointer<Uint16>,
              Pointer<Void>,
              Pointer<Void>,
              int,
              int,
              Pointer<Void>,
              Pointer<Uint16>,
              Pointer<_StartupInfo>,
              Pointer<_ProcessInformation>,
            )
          >('CreateProcessW');

  static final _Kernel32 instance = _Kernel32._(
    DynamicLibrary.open('kernel32.dll'),
  );

  final Pointer<Void> Function() getProcessHeap;
  final Pointer<Void> Function(Pointer<Void>, int, int) heapAlloc;
  final int Function(Pointer<Void>, int, Pointer<Void>) heapFree;
  final int Function(int) closeHandle;
  final int Function() getLastError;
  final int Function() getCurrentProcess;
  final int Function(int, int) terminateProcess;
  final int Function(
    Pointer<Uint16>,
    Pointer<Uint16>,
    Pointer<Void>,
    Pointer<Void>,
    int,
    int,
    Pointer<Void>,
    Pointer<Uint16>,
    Pointer<_StartupInfo>,
    Pointer<_ProcessInformation>,
  )
  createProcess;
}

/// Ends the current process immediately via Win32 `TerminateProcess`, releasing
/// its file locks and loaded binaries within milliseconds instead of waiting
/// for native plugin/engine teardown.
Never terminateCurrentProcessImmediately(int exitCode) {
  if (Platform.isWindows) {
    final k32 = _Kernel32.instance;
    k32.terminateProcess(k32.getCurrentProcess(), exitCode);
  }
  exit(exitCode);
}

/// Runs a .cmd file with cmd.exe without a console window and returns its
/// process id. The script keeps running after this app exits.
///
/// Win32 CreateProcessW is used because `ProcessStartMode.detached` gives the
/// script no console, so every tool it calls would open its own window.
int startHiddenCmdScript(String scriptPath, {required String workingDir}) {
  final k32 = _Kernel32.instance;
  final heap = k32.getProcessHeap();
  final allocated = <Pointer<Void>>[];
  Pointer<Void> alloc(int bytes) {
    final pointer = k32.heapAlloc(heap, _heapZeroMemory, bytes);
    if (pointer == nullptr) throw StateError('HeapAlloc failed');
    allocated.add(pointer);
    return pointer;
  }

  Pointer<Uint16> utf16(String value) {
    final units = value.codeUnits;
    final pointer = alloc((units.length + 1) * 2).cast<Uint16>();
    pointer.asTypedList(units.length + 1)
      ..setAll(0, units)
      ..[units.length] = 0;
    return pointer;
  }

  final cmdExe =
      Platform.environment['COMSPEC'] ??
      '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}'
          r'\System32\cmd.exe';
  final cleanScript = scriptPath.replaceAll('"', '');
  final commandLine = '"$cmdExe" /d /s /c ""$cleanScript""';
  try {
    final startup = alloc(sizeOf<_StartupInfo>()).cast<_StartupInfo>();
    startup.ref
      ..cb = sizeOf<_StartupInfo>()
      ..flags = _startfUseShowWindow
      ..showWindow = _swHide;
    final info = alloc(
      sizeOf<_ProcessInformation>(),
    ).cast<_ProcessInformation>();
    final created = k32.createProcess(
      nullptr,
      utf16(commandLine),
      nullptr,
      nullptr,
      0,
      _createNoWindow | _createNewProcessGroup,
      nullptr,
      utf16(workingDir),
      startup,
      info,
    );
    if (created == 0) {
      throw ProcessException(
        cmdExe,
        [scriptPath],
        'update helper did not start',
        k32.getLastError(),
      );
    }
    if (info.ref.thread != 0) k32.closeHandle(info.ref.thread);
    if (info.ref.process != 0) k32.closeHandle(info.ref.process);
    return info.ref.processId;
  } finally {
    for (final pointer in allocated) {
      k32.heapFree(heap, 0, pointer);
    }
  }
}
