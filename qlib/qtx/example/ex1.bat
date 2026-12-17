@echo off
setlocal

if "%btick2%"=="" (
  pushd "%~dp0\..\..\.."
  set "btick2=%CD%"
  popd
)

pushd "%btick2%"

echo === 1. Raw-q bootstrap verifier ===
q qlib/qtx/bootstrap.q
if errorlevel 1 goto :fail

echo.
echo === 2. Discover qtx tests (info) ===
q qtx.q -repo btick2 -lib qtx info
if errorlevel 1 goto :fail

echo.
echo === 3. Run single assertion by auid ===
q qtx.q -repo btick2 -lib qtx test qtx1.assertions.1
if errorlevel 1 goto :fail

echo.
echo === 4. Run datetime tests with hybrid coverage ===
q qtx.q -repo btick2 -lib datetime coverage
if errorlevel 1 goto :fail

echo.
echo === 5. Run multiple libs in isolated subprocesses ===
q qtx.q -repo btick2 -lib qtx,datetime,os -isolate 1 test all
if errorlevel 1 goto :fail

echo.
echo === 6. Run multiple libs concurrently via persistent worker pool (compute + pm3) ===
q qtx.q -repo btick2 -lib qtx,datetime,os -workers 2 test all
if errorlevel 1 goto :fail

echo.
echo ALL EXAMPLES PASSED
popd
exit /b 0

:fail
echo.
echo EXAMPLE FAILED (errorlevel=%errorlevel%)
popd
exit /b 1
