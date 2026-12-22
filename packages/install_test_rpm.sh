#!/bin/bash

#set -x

# parse arugments
rpmFiles=""
debugFlag=0
helpFlag=0
n=0
while test $# != 0; do
  case $1 in
    -h | --help)
      helpFlag=1
      shift
      ;;
    -d | --debug)
      debugFlag=1
      shift
      ;;
    --)
      shift
      break
      ;;
    -*)
      $ECHO >&2 "ERROR: unknown option '$1'"
      exit 1
      ;;
    *)
      rpmFiles="$rpmFiles $1"
      shift
      ;;
  esac
done
while test $# != 0; do
  rpmFiles="$rpmFiles $1"
  shift
done
if test $helpFlag -eq 1; then
  echo "Usage: $0 [options] <RPM files>..."
  echo ""
  echo "Options:  -d|--debug  enable debugging"
  echo "          -h|--help   print help"
  exit 0
fi

# check arguments
if test -z "$rpmFiles"; then
  echo >&2 ERROR: no RPM files given!
  exit 1
fi

# get temporary file
tmpFile=`mktemp /tmp/test_rpm-XXXXXX`
if test -z "$tmpFile"; then
  echo >&2 "ERROR: cannot create temporary file!"
  exit 1
fi

# set error handler: execute bash shell
trap 'echo "ERRPR at line $LINENO: command '\''$BASH_COMMAND'\'' failed with exit code $?" && /bin/bash' ERR
set -Eeuo pipefail

# install/upgrade packages
if type yum 1>/dev/null 2>/dev/null; then
  yum -y update 1>/dev/null 2>/dev/null
  yum -y upgrade 1>/dev/null 2>/dev/null
  yum -y install \
    procps \
    \
    lzo \
    mariadb \
    libpq \
    1>/dev/null 2>/dev/null
fi
if type zypper 1>/dev/null 2>/dev/null; then
  zypper -q refresh 1>/dev/null 2>/dev/null
  zypper -q update -y 1>/dev/null 2>/dev/null
  zypper -q install -y \
    procps \
    1>/dev/null 2>/dev/null
fi

# install required base packages
if type yum 1>/dev/null 2>/dev/null; then
  echo -n "Update packages..."

  yum -y update 1>/dev/null 2>/dev/null
  yum -y install \
    initscripts \
    openssl \
    jre \
    psmisc \
    1>/dev/null 2>$tmpFile
  if test $? -eq 0; then
    echo "OK"
  else
    echo "FAIL"
    cat $tmpFile
    rm -f $tmpFile
    exit 1
  fi
fi
if type zypper 1>/dev/null 2>/dev/null; then
  echo -n "Update packages..."

  zypper -q refresh 1>/dev/null 2>/dev/null
  zypper -q update -y 1>/dev/null 2>/dev/null
  zypper -q install -y \
    openssl \
    jre \
    psmisc \
    1>/dev/null 2>$tmpFile
  if test $? -eq 0; then
    echo "OK"
  else
    echo "FAIL"
    cat $tmpFile
    rm -f $tmpFile
    exit 1
  fi
fi

# install rpm
rpm -i $rpmFiles

# simple command test
bar --version 1>/dev/null
bar --help 1>/dev/null
barcontrol --help 1>/dev/null

# simple server test
bar-debug --server --debug-systemd --debug-run-time=60
bar --server &
pid=$!
sleep 20
barcontrol --ping
barcontrol --list
(kill $pid 2>/dev/null || true)

# debug
if test $debugFlag -eq 1; then
  /bin/bash
fi

# free resources
rm -f $tmpFile

exit 0
