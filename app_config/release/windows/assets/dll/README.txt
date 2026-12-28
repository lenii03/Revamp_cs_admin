Place Visual C++ Redistributable runtime DLLs (e.g. msvcp140.dll, vcruntime140.dll, vcruntime140_1.dll) in this folder so `app_config release` bundles them next to `cs_admin.exe`.

Source folder on a Windows machine with Visual Studio 2022:
  C:\Program Files\Microsoft Visual Studio\2022\<edition>\VC\Redist\MSVC\<version>\x64\Microsoft.VC143.CRT

Alternatively, pass `--dll-dir <path>` to `app_config release`.
