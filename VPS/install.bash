#!/bin/bash

git clone https://github.com/Momi-V/NixOS.git
mv /etc/nixos/ ./nixos.bak
ln -s /root/NixOS/VPS/ /etc/nixos
nix-channel --remove nixos

nixos-rebuild switch --flake=.#VPS --upgrade-all --install-bootloader --option "experimental-features" "nix-command flakes"

mkdir /var/dyndns
cd /var/dyndns

read -p "Auth Token: " TK

cat <<EOL > domain.key
$TK
EOL
