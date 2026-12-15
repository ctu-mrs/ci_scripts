#!/bin/bash

set -e

trap 'last_command=$current_command; current_command=$BASH_COMMAND' DEBUG
trap 'echo "$0: \"${last_command}\" command failed with exit code $?"' ERR

REPOSITORY_NAME=$1

WORKSPACE=/etc/docker/workspace

## | ---------------- initialize the workspace ---------------- |

echo "$0: installing dependencies using rosdep"

apt-get update

# retried: one unreachable source fails the whole update, e.g. "HTTP Error 503: Service Unavailable" from github.io
for i in 1 2 3 4; do rosdep update --include-eol-distros --rosdistro=noetic && break; [ $i -lt 4 ] || exit 1; echo "$0: rosdep update failed, retrying"; sleep 5; done

rosdep install -y -v --rosdistro=noetic --from-path $WORKSPACE/src

cd $WORKSPACE

source /opt/ros/noetic/setup.bash
catkin build

source $WORKSPACE/devel/setup.bash

## | --- run tests an all ros packages within the repository -- |

catkin test --limit-status-rate 0.2 -p 1 -s

echo "$0: tests finished"
