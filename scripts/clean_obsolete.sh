#!/usr/bin/env bash
# Deletes source files that older versions shipped and newer ones replaced (unzipping over a folder doesn't remove them).
cd "$(dirname "$0")/.."
rm -f Sources/Quickmoji/Giphy.swift
