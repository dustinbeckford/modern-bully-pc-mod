@echo off
rem Builds xinput1_3.dll (32-bit) for Bully: Scholarship Edition. Needs Visual Studio Build Tools (C++).
setlocal
set VCVARS=
for %%v in (2022 2019) do if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\%%v\BuildTools\VC\Auxiliary\Build\vcvarsall.bat" if not defined VCVARS set "VCVARS=%ProgramFiles(x86)%\Microsoft Visual Studio\%%v\BuildTools\VC\Auxiliary\Build\vcvarsall.bat"
if not defined VCVARS ( echo Visual Studio Build Tools not found & exit /b 1 )
call "%VCVARS%" x86 >nul || exit /b 1
cd /d "%~dp0"
cl /nologo /O2 /W3 /MT /LD /D_CRT_SECURE_NO_WARNINGS xinput_ps.c /link /DEF:xinput_ps.def /OUT:xinput1_3.dll || exit /b 1
del /q xinput_ps.obj xinput_ps.exp xinput_ps.lib 2>nul
echo Built xinput1_3.dll
