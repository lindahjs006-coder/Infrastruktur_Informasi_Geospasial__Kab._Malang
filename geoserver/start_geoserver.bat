@echo off
if "%GEOSERVER_HOME%"=="" (
  echo Set GEOSERVER_HOME to your local GeoServer folder first.
  exit /b 1
)
if not exist "%GEOSERVER_HOME%\bin\startup.bat" (
  echo GeoServer startup.bat was not found. Check GEOSERVER_HOME.
  exit /b 1
)
call "%GEOSERVER_HOME%\bin\startup.bat"
