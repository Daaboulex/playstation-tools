# Changelog

All notable changes to playstation-tools are recorded here, following
[Keep a Changelog](https://keepachangelog.com/) and
[Semantic Versioning](https://semver.org/).

## [Unreleased]

Current version: 0.0.1. A command-line tool for jailbroken PS4 and PS5 consoles.

### Added

- `pst` with its commands for status, payload updates, game folders, fake packages and saves.
- The NixOS module for Linux on the PS5.
- `psviethoa-fpkg-builder`, PSVIETHOA FPKG Builder for PS5 fake packages, following its releases.
- `pst game-patches`: PS5 game patch XML files from a hand-picked list of repositories.
- `pst payload-update --replace` and `pst payload-remove`: swap a store payload for its developer's release and delete payloads.
- `pst playden-files`: copy files such as mods and settings into a Playden game's folder.
- pst starts ftpsrv when the PS5's FTP port refuses and stops it when the command ends.
