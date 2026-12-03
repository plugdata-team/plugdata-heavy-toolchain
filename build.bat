@echo off
setlocal

echo == build.bat starting, cwd=%CD% ==
where tar >nul 2>&1 || (echo ERROR: tar.exe not found & exit /b 1)
where python >nul 2>&1 || (echo ERROR: python not found & exit /b 1)

if not exist "Heavy" mkdir "Heavy" || (echo ERROR: cannot create Heavy & exit /b 1)

echo == fetching minGW ==
powershell -NoProfile -Command "$ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri https://github.com/plugdata-team/plugdata-heavy-toolchain/releases/download/minGW_package/minGW.zip -OutFile minGW.zip"
if errorlevel 1 (echo ERROR: failed to download minGW.zip & exit /b 1)
if not exist "minGW.zip" (echo ERROR: minGW.zip missing after download & exit /b 1)

echo == extracting minGW ==
tar -xf minGW.zip -C Heavy
if errorlevel 1 (echo ERROR: tar failed on minGW.zip & exit /b 1)

if not exist "Heavy\usr\bin\bash.exe" (echo ERROR: no Heavy\usr\bin\bash.exe after extraction & exit /b 1)
if not exist "Heavy\usr\bin\make.exe" (echo ERROR: no Heavy\usr\bin\make.exe after extraction & exit /b 1)

echo == copying resources ==
if not exist ".\Heavy\usr\etc\linkers" mkdir ".\Heavy\usr\etc\linkers"

copy /Y resources\heavy-static.a Heavy\usr\lib\heavy-static.a
if errorlevel 1 (echo ERROR: copy heavy-static.a failed & exit /b 1)
copy /Y resources\daisy_makefile Heavy\usr\etc\daisy_makefile
if errorlevel 1 (echo ERROR: copy daisy_makefile failed & exit /b 1)
copy /Y .\resources\*.lds .\Heavy\usr\etc\linkers
if errorlevel 1 (echo ERROR: copy .lds failed & exit /b 1)
for %%F in (simple.json simple_touch.json terrarium.json versio.json hothouse.json) do (
    copy /Y ".\resources\%%F" ".\Heavy\usr\etc\%%F"
    if errorlevel 1 (echo ERROR: copy %%F failed & exit /b 1)
)

xcopy /E /H /C /I resources\usb_driver Heavy\usr\etc\usb_driver
if errorlevel 1 (echo ERROR: xcopy usb_driver failed & exit /b 1)
xcopy /E /H /C /I resources\usb_driver Heavy\etc\usb_driver
if errorlevel 1 (echo ERROR: xcopy usb_driver to Heavy\etc failed & exit /b 1)

if exist ".\Heavy\usr\arm-none-eabi\lib\arm" rd /S /Q ".\Heavy\usr\arm-none-eabi\lib\arm"

echo == building libdaisy ==
pushd libdaisy || (echo ERROR: cannot enter libdaisy & exit /b 1)
echo ../Heavy/usr/bin/make.exe GCC_PATH=../Heavy/usr/bin > build.sh
call ..\Heavy\usr\bin\bash.exe --login build.sh
if errorlevel 1 (echo ERROR: libdaisy build failed & popd & exit /b 1)
if exist "doc" rd /S /Q "doc"
if exist "tests" rd /S /Q "tests"
if exist "Drivers\CMSIS_5\CMSIS_Review_Meeting_2020.pdf" del /Q "Drivers\CMSIS_5\CMSIS_Review_Meeting_2020.pdf"
if exist "Drivers\CMSIS_5\CMSIS\DSP" rd /S /Q "Drivers\CMSIS_5\CMSIS\DSP"
if exist "Drivers\CMSIS_5\CMSIS\DoxyGen" rd /S /Q "Drivers\CMSIS_5\CMSIS\DoxyGen"
if exist "Drivers\CMSIS_5\CMSIS\NN" rd /S /Q "Drivers\CMSIS_5\CMSIS\NN"
if exist "Drivers\CMSIS_5\CMSIS\RTOS2" rd /S /Q "Drivers\CMSIS_5\CMSIS\RTOS2"
if exist "Drivers\CMSIS_5\CMSIS\RTOS" rd /S /Q "Drivers\CMSIS_5\CMSIS\RTOS"
if exist "Drivers\CMSIS-DSP" rd /S /Q "Drivers\CMSIS-DSP"
popd

echo == building OwlProgram libs ==
pushd OwlProgram || (echo ERROR: cannot enter OwlProgram & exit /b 1)
echo ../Heavy/usr/bin/make.exe libs PLATFORM=OWL2 TOOLROOT=../Heavy/usr/bin/ > build.sh
call ..\Heavy\usr\bin\bash.exe --login build.sh
if errorlevel 1 (echo ERROR: OwlProgram libs build failed & popd & exit /b 1)
popd

echo == copying libraries ==
xcopy /E /H /C /I libdaisy Heavy\usr\lib\libdaisy
if errorlevel 1 (echo ERROR: xcopy libdaisy failed & exit /b 1)
xcopy /E /H /C /I OwlProgram Heavy\usr\lib\OwlProgram
if errorlevel 1 (echo ERROR: xcopy OwlProgram failed & exit /b 1)
xcopy /E /H /C /I dpf Heavy\usr\lib\dpf
if errorlevel 1 (echo ERROR: xcopy dpf failed & exit /b 1)
xcopy /E /H /C /I dpf-widgets Heavy\usr\lib\dpf-widgets
if errorlevel 1 (echo ERROR: xcopy dpf-widgets failed & exit /b 1)
xcopy /E /H /C /I pdvg Heavy\usr\lib\pdvg
if errorlevel 1 (echo ERROR: xcopy pdvg failed & exit /b 1)

echo == fetching FirmwareSender ==
powershell -NoProfile -Command "$ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -Uri https://github.com/Wasted-Audio/FirmwareSender_plugdata/releases/download/plugdata/FirmwareSender-windows.zip -OutFile FirmwareSender.zip"
if errorlevel 1 (echo ERROR: failed to download FirmwareSender.zip & exit /b 1)

if not exist ".\Heavy\usr\lib\OwlProgram\Tools" mkdir ".\Heavy\usr\lib\OwlProgram\Tools"
tar -xf FirmwareSender.zip -C .\Heavy\usr\lib\OwlProgram\Tools
if errorlevel 1 (echo ERROR: tar failed on FirmwareSender.zip & exit /b 1)

echo == packaging heavy with pyinstaller ==
python -m ensurepip
if errorlevel 1 (echo ERROR: ensurepip failed & exit /b 1)
python -m pip install poetry poetry-pyinstaller-plugin pyinstaller
if errorlevel 1 (echo ERROR: pip install of build tools failed & exit /b 1)

pushd hvcc || (echo ERROR: cannot enter hvcc & exit /b 1)
python -m pip install -e .
if errorlevel 1 (echo ERROR: pip install -e . failed in hvcc & popd & exit /b 1)
python -m poetry build
if errorlevel 1 (echo ERROR: poetry build failed in hvcc & popd & exit /b 1)
popd

if not exist ".\Heavy\usr\bin\Heavy" mkdir ".\Heavy\usr\bin\Heavy"
if not exist ".\hvcc\dist\pyinstaller\win_amd64\Heavy.exe" (echo ERROR: PyInstaller produced no Heavy.exe & exit /b 1)
move /Y ".\hvcc\dist\pyinstaller\win_amd64\Heavy.exe" ".\Heavy\usr\bin\Heavy\"
if errorlevel 1 (echo ERROR: move Heavy.exe failed & exit /b 1)

if not exist "VERSION" (echo ERROR: VERSION file missing & exit /b 1)
copy /Y VERSION Heavy\VERSION
if errorlevel 1 (echo ERROR: copy VERSION failed & exit /b 1)

if exist "Toolchain" rd /S /Q "Toolchain"
move /Y Heavy Toolchain
if errorlevel 1 (echo ERROR: could not rename Heavy to Toolchain & exit /b 1)

echo == build.bat finished: Toolchain ready ==
endlocal
exit /b 0
