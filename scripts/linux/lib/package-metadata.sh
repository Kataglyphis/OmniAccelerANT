#!/usr/bin/env bash
# What apt, a software centre and an AppImage updater read in the packages of both products; needs antfrastructure.sh's KATAGLYPHIS_REPO_ROOT.
_project_url=https://github.com/Kataglyphis/OmniAccelerANT
export APP_PACKAGING_MAINTAINER="Kataglyphis <contact@jonasheinle.de>"
export APP_PACKAGING_HOMEPAGE="${_project_url}"
export APP_PACKAGING_DEB_INSTALLED_SIZE=1
export APP_PACKAGING_DEB_COPYRIGHT_FILE="${KATAGLYPHIS_REPO_ROOT:?source lib/antfrastructure.sh first}/LICENSE"
export APP_PACKAGING_DEB_CHANGELOG="Release notes: ${_project_url}/releases/tag/v@VERSION@"
export APP_PACKAGING_FLATPAK_RUNTIME_REPO=https://flathub.org/repo/flathub.flatpakrepo
# [0-9], since a bare * would also match a GPU package, whose name goes on after the product's.
export APP_PACKAGING_APPIMAGE_UPDATE_INFO='gh-releases-zsync|Kataglyphis|OmniAccelerANT|latest|@PACKAGE@-[0-9]*-@ARCH@.AppImage.zsync'
