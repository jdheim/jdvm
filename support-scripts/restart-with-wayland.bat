@REM RESTARTS CONTAINER ON WINDOWS USING WAYLAND WITH X11 FALLBACK

@REM
@REM Copyright 2024 JDHeim.com
@REM SPDX-License-Identifier: Apache-2.0
@REM

@echo off
setlocal

set IMAGE_VERSION=latest-ea
set IMAGE_NAME=jdvm
set IMAGE_NAMESPACE=jdheim
set CONTAINER_NAME=%IMAGE_NAME%

echo Stopping %CONTAINER_NAME%...
docker container stop "%CONTAINER_NAME%" > nul 2>&1

echo Removing %CONTAINER_NAME%...
docker container rm "%CONTAINER_NAME%" > nul 2>&1

echo Checking for a newer image %IMAGE_NAMESPACE%/%IMAGE_NAME%:%IMAGE_VERSION%...
docker image pull "%IMAGE_NAMESPACE%/%IMAGE_NAME%:%IMAGE_VERSION%"

echo Starting %IMAGE_NAMESPACE%/%IMAGE_NAME%:%IMAGE_VERSION%...
docker container run --privileged -d ^
    --name "%CONTAINER_NAME%" ^
    --hostname "%CONTAINER_NAME%" ^
    -p 80:80 -p 443:443 ^
    --mount source=home,target=/home/dev ^
    --mount source=containerd,target=/var/lib/containerd ^
    --mount source=docker,target=/var/lib/docker ^
    --mount type=bind,source="%USERPROFILE%/shared",target=/mnt/shared ^
    --mount type=bind,source=/mnt/host/wslg,target=/mnt/wslg ^
    --env PULSE_SERVER="unix:/mnt/wslg/PulseServer" ^
    --env DISPLAY=":0" ^
    --env WAYLAND_DISPLAY="wayland-0" ^
    --ipc host ^
    --shm-size 2g ^
    "%IMAGE_NAMESPACE%/%IMAGE_NAME%:%IMAGE_VERSION%" > nul

echo Cleaning dangling images...
docker image prune -f > nul

echo SUCCESS! Happy coding! ;)
pause
endlocal
