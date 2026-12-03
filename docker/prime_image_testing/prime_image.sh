#!/bin/bash

#
# ./prime_image.sh <base image> <variant>
#

set -e

trap 'last_command=$current_command; current_command=$BASH_COMMAND' DEBUG
trap 'echo "$0: \"${last_command}\" command failed with exit code $?"' ERR

# get the path to this script
MY_PATH=`dirname "$0"`
MY_PATH=`( cd "$MY_PATH" && pwd )`

REPO_PATH=$MY_PATH/../..
source $REPO_PATH/helpers/retry.sh

cd $MY_PATH

BASE_IMAGE=$1
OUTPUT_IMAGE=$2
PPA_VARIANT=$3
ARTIFACT_FOLDER=$4
REPOSITORY_NAME=$5

[ -z $BASE_IMAGE ] && BASE_IMAGE=ctumrs/ros_jazzy:latest
[ -z $OUTPUT_IMAGE ] && OUTPUT_IMAGE=jazzy_testing
[ -z $PPA_VARIANT ] && PPA_VARIANT=testing
[ -z $ARTIFACTS_FOLDER ] && ARTIFACTS_FOLDER=/tmp/artifacts
[ -z $REPOSITORY_NAME ] && REPOSITORY_NAME=buildfarm2

[ -z $RUN_LOCALLY ] && RUN_LOCALLY=false

$REPO_PATH/helpers/wait_for_docker.sh

retry 4 docker pull $BASE_IMAGE

docker buildx use default

if ! $RUN_LOCALLY; then

  echo "$0: logging in to docker registry"

  retry 4 bash -c 'echo "$PUSH_TOKEN" | docker login ghcr.io -u ctumrsbot --password-stdin'

fi

cp $REPO_PATH/helpers/add_private_ppa.sh ./
trap 'rm -f add_private_ppa.sh' EXIT

PRIVATE_PPA_SECRET_ARG=()
if [[ -n ${PRIVATE_PPA_TOKEN:-} ]]; then
  PRIVATE_PPA_SECRET_ARG=(--secret id=PRIVATE_PPA_TOKEN,env=PRIVATE_PPA_TOKEN)
fi

docker build . --file Dockerfile \
  --build-arg BASE_IMAGE=${BASE_IMAGE} \
  --build-arg PPA_VARIANT=${PPA_VARIANT} \
  "${PRIVATE_PPA_SECRET_ARG[@]}" \
  --tag ${OUTPUT_IMAGE} --progress plain

rm -f add_private_ppa.sh
if ! $RUN_LOCALLY; then

  docker tag $OUTPUT_IMAGE ghcr.io/ctu-mrs/$REPOSITORY_NAME:$OUTPUT_IMAGE
  retry 4 docker push ghcr.io/ctu-mrs/$REPOSITORY_NAME:$OUTPUT_IMAGE

fi
