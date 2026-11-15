# Third-Party Licensing Notes

## Included source

The project includes original NOSTIXEL Flutter and Android bridge code, SQLite persistence, and the upstream mGBA source tree under `third_party/mgba`.

## mGBA integration

The emulator core is sourced from the upstream mGBA project: https://github.com/mgba-emu/mgba

mGBA is distributed under the Mozilla Public License 2.0 (MPL-2.0). Before shipping, the integration must review:

- exact source files and dependencies included
- required notices and attribution copies
- source availability obligations for modified MPL-covered files
- distribution structure and legal review for the final Android release

The NOSTIXEL frontend is not automatically required to become open source solely because the emulator core is MPL-licensed, but the final distribution must still be checked for compliance.
