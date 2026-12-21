@echo off
setlocal EnableExtensions
set "ROOT=%~dp0"
for %%I in ("%ROOT%..") do set "PROJECT=%%~fI"
set "GODOT=%GODOT%"
if not defined GODOT for %%I in ("%PROJECT%\work\Godot_v4.6.1-stable_win64_console.exe") do if exist "%%~fI" set "GODOT=%%~fI"
set "SDK=%ANDROID_SDK_ROOT%"
if not defined SDK set "SDK=F:\Android\Sdk"
set "JAVA_HOME=%JAVA_HOME%"
if not defined JAVA_HOME set "JAVA_HOME=C:\Program Files\Android\Android Studio\jbr"
set "PATH=%JAVA_HOME%\bin;%SDK%\platform-tools;%PATH%"
set "PYTHON=%PYTHON%"
if not defined PYTHON set "PYTHON=%LOCALAPPDATA%\Python\bin\python.exe"
set "KEYSTORE=%SCRAPYARD_KEYSTORE%"
if not defined KEYSTORE set "KEYSTORE=%PROJECT%\work\editor_data\keystores\debug.keystore"
if not exist "%GODOT%" (echo Godot console executable not found. Set GODOT.& exit /b 1)
if not exist "%SDK%\build-tools\35.0.0\zipalign.exe" (echo Android SDK build-tools 35.0.0 not found. Set ANDROID_SDK_ROOT.& exit /b 1)
if not exist "%KEYSTORE%" (echo Debug keystore not found: %KEYSTORE%& exit /b 1)
if not exist "%JAVA_HOME%\bin\java.exe" (echo Java not found. Set JAVA_HOME.& exit /b 1)
if not exist "%PYTHON%" (echo Python not found: %PYTHON%& exit /b 1)
if not exist "%PROJECT%\work" mkdir "%PROJECT%\work"
"%GODOT%" --headless --path "%ROOT%game" --editor --quit
if errorlevel 1 exit /b 1
"%GODOT%" --headless --path "%ROOT%game" --check-only --script res://yard.gd
if errorlevel 1 exit /b 1
if errorlevel 1 exit /b %errorlevel%
"%GODOT%" --headless --path "%ROOT%game" --export-debug Android "%PROJECT%\work\Scrapyard-base.apk"
if errorlevel 1 exit /b %errorlevel%
"%PYTHON%" "%ROOT%Rebuild.py" "%PROJECT%\work\Scrapyard-base.apk" "%ROOT%Scrapyard.apk" --sdk "%SDK%" --keystore "%KEYSTORE%"
if errorlevel 1 exit /b %errorlevel%
"%SDK%\build-tools\35.0.0\aapt.exe" dump badging "%ROOT%Scrapyard.apk" | findstr /C:"targetSdkVersion:'36'"
if errorlevel 1 exit /b 1
"%SDK%\build-tools\35.0.0\aapt.exe" dump badging "%ROOT%Scrapyard.apk" | findstr /C:"name='org.nightworks.scrapyard'"
if errorlevel 1 exit /b 1
call "%SDK%\build-tools\35.0.0\apksigner.bat" verify --verbose "%ROOT%Scrapyard.apk"
exit /b %errorlevel%
