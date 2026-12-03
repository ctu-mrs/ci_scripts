#!/bin/bash

set -e

trap 'last_command=$current_command; current_command=$BASH_COMMAND' DEBUG
trap 'echo "$0: \"${last_command}\" command failed with exit code $?"' ERR

# get the path to this script
MY_PATH=`dirname "$0"`
MY_PATH=`( cd "$MY_PATH" && pwd )`

REPO_PATH=$MY_PATH/../..
source $REPO_PATH/helpers/retry.sh

## | -------------------------- args -------------------------- |

BASE_IMAGE=$1
PPA_VARIANT=$2
OUTPUT_IMAGE=$3
PATH_TO_DOCKER_FOLDER=$4
PLATFORM=$5

[ -z $RUN_LOCALLY ] && RUN_LOCALLY=false

# default for testing
[ -z $BASE_IMAGE ] && BASE_IMAGE=ctumrs/ros_jazzy:latest
[ -z $PPA_VARIANT ] && PPA_VARIANT=unstable
[ -z $OUTPUT_IMAGE ] && OUTPUT_IMAGE=ctumrs/realsense:$PPA_VARIANT
[ -z $PATH_TO_DOCKER_FOLDER ] && PATH_TO_DOCKER_FOLDER=~/git/realsense/docker
[ -z $PLATFORM ] && PLATFORM=linux/amd64,linux/arm64

## | ---------------------- derived args ---------------------- |

$REPO_PATH/helpers/wait_for_docker.sh

docker buildx create --name container --driver=docker-container --use

if ! $RUN_LOCALLY; then

  echo "$0: logging in to docker registry"

  retry 4 docker login --username klaxalk --password $DOCKERHUB

fi

echo "$0: building the image"

cd $PATH_TO_DOCKER_FOLDER

docker buildx build . --file Dockerfile --build-arg BASE_IMAGE=${BASE_IMAGE} --build-arg PPA_VARIANT=${PPA_VARIANT} --tag ${OUTPUT_IMAGE} --progress plain --platform=${PLATFORM} --push
