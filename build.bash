#!/bin/bash

sudo nixos-rebuild build --keep-going --upgrade-all -I nixos-config=./desktop/configuration.nix
