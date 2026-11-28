# PS5 fake packages

How a PS5 game dump becomes a fake package (fPKG) and runs on a jailbroken PS5, read from each
project's own page on 2026-11-27. These are for games you own, dumped from your own discs or
installs, on consoles you own.

## The pieces

| Piece | What it does | Source |
|---|---|---|
| ELF loader | Takes every payload on port 9021; the jailbreak leaves it running | [ps5upload FAQ][faq] |
| kstuff | Live kernel patches; installing and launching an fPKG needs it. Only one runs: a second one stacks another copy | [ps5upload FAQ][faq] |
| kstuff with fPKG support up to 13.60 | On firmware 11.61 to 13.60 an installed fPKG starts only with it; with an older kstuff the package installs and the game does not start | [ps5upload FAQ][faq] |
| `a53_ppr_install_fast.elf` | From drakmor's ppr-patch; loaded when the console refuses an fPKG install | [ps5upload FAQ][faq] |
| ShadowMountPlus | Mounts game folders and images, registers installed packages, installs PKGs, updates, DLC and backports from its web page on port 10101; needs kstuff-lite 1.07 or newer | [ShadowMountPlus][smp] |
| Kraken Mount | Puts an fPKG on the home screen straight from the `.pkg` file without installing it; runs without ShadowMountPlus beside it | [ps5upload FAQ][faq] |
| An fPKG builder | Turns a dump folder or image into a package: [PSVIETHOA FPKG Builder][psv] (this flake's `psviethoa-fpkg-builder`), [fpkg-cli][fpkgcli], [ps5-ultrapack][ultra] | each project |

The kstuff builds with fPKG support for 12.x and 13.x were shared in November 2026 as public test
builds outside GitHub, named like `kstuff-1.15-dr-test3`. The kstuff-lite release on GitHub,
v1.11, lists fPKG support up to 11.40 and a fix for 11.60 ([kstuff-lite releases][kl]).

## Load order

1. The jailbreak and its ELF loader.
2. kstuff, one variant only.
3. ShadowMountPlus.
4. Everything else (FTP, DNS, the clock).
5. OnionHEN, last, after a delay of about 5 s, with its bundled kstuff off
   ([game-patches.md](game-patches.md)).

The ps5upload FAQ gives this order. ShadowMountPlus's README shows an autoload that starts
ShadowMountPlus first and kstuff after a 3000 ms delay. kstuff's own game automount stays off
while `/data/.kstuff_noautomount` exists, which leaves mounting to ShadowMountPlus; the 1.15 test3
build prints "Automount disabled by /data/.kstuff_noautomount" (read from the binary,
2026-11-27).

## Installed, mounted or neither

| Way | Space | Load speed | Needs |
|---|---|---|---|
| Install the fPKG | The game once more on internal storage | Not measured | kstuff with fPKG support, ShadowMountPlus to register it |
| Kraken Mount the `.pkg` | The package only | Not measured | Kraken Mount, without ShadowMountPlus |
| ShadowMountPlus, folder or image | The folder or image only | By format, below | ShadowMountPlus, kstuff |

ShadowMountPlus image formats, from its README:

| Format | What it is | Its README says |
|---|---|---|
| `.ffpkg` | UFS2 disk image | Preferred for most games |
| `.exfat` | exFAT disk image | For games that need external-drive behaviour; format it with a 64 KB allocation unit |
| `.ffpfs` | PFS disk image | Supported |
| `.ffpfsc` | Compressed PFS container around another image | Compression can affect loading; best for games without heavy streaming |

The files of a folder, `.ffpkg`, `.exfat` or `.ffpfs` sit at the image's root, with no extra
game directory inside.

## What a build adds, changes and leaves out

PSVIETHOA FPKG Builder 3.2.0 with its defaults, from `fpkg-cli --help` and its
[changelog][psvlog]. The engine is drakmor's LibProsperoPkg (`--no-sony-sdk`) or Sony's
Publishing Tools 2.79 through Wine.

| Item | What the build does | Why |
|---|---|---|
| Outer image | PLAINTEXT_NOAUTH, a FIH debug package (signature byte `0x00`); `--image native` for AES-XTS | drakmor's fpkg-gui uses the same default; the 1.15 test3 kstuff carries a patch for both modes |
| `param.json` `applicationDrmType` | Set to `standard`; `--keep-drm` keeps it | |
| `param.json` `versionFileUri` | Cleared; `--keep-version-uri` keeps it | |
| `param.json` `requiredSystemSoftwareVersion` | Lowered to the game's SDK when higher; `--keep-required-fw` keeps it | |
| `param.json` `attribute3` | Kept | It holds the PS5 Pro Enhanced, 120 Hz and VRR flags |
| PlayGo | The dump's chunk layout is kept; every scenario lists every chunk | A retail scenario that lists only part of the chunks made one game show CE-108111-2 |
| Empty PlayGo chunks | Get an uncompressed 1 MiB placeholder (Sony SDK engine) | The PS5 counts an empty chunk as not installed and a game waiting for it stops at "Installing game 0GB/0" |
| `sce_sys/keystone` | Needed, 96 bytes, by the Sony SDK engine only | |
| Dump leftovers | `_DUBLEX_` and Unreal Engine `Saved` folders left out; `--keep-dump-leftovers` keeps them | |
| AMPR emulator leftovers | `ampr_emu.index` left out; `--keep-ampr` keeps it | |
| DLC emulator | `dlc_emu.ini` and its `fakelib` modules kept; `--strip-dlc-emu` removes them | |
| Lost `sce_sys` metadata | Restored from Sony's `*_sc.pkg` only with `--restore-metadata`, which needs the internet | |

## Backports

- A backport lowers the SDK version a game declares in `eboot.bin` and its modules, so a game
  built for newer firmware starts on older firmware ([ps5-ultrapack][ultra]).
- When the older firmware lacks functions the game uses, patched system libraries go into the
  game's `fakelib/` folder; BackPork mounts `app0/fakelib` over `common/lib` before the game
  starts ([kstuff-a53][ka53]).
- The libraries come from your own firmware; [BackPork][bp] publishes the patches. ShadowMountPlus
  applies matching backports and sets a fakelib mode per game ([ShadowMountPlus][smp]).

## Measured on 13.40

On 2026-11-27 a game dump was rebuilt with PSVIETHOA FPKG Builder 3.2.0 (`fpkg-cli build
--no-sony-sdk`, default preset), passed `fpkg-cli verify --full`, installed through
ShadowMountPlus from a USB drive and ran on a PS5 at 13.40, with the kstuff 1.15 test3 build loaded
in place of kstuff-lite. The same game's package as first received failed `fpkg-cli verify` on
its CNT header's RSA wrap; the rebuild from its unpacked folder passed.

## Checking a package

| Command | What it reads |
|---|---|
| `fpkg-cli pkg-info <file.pkg>` | Package type, image mode, content ID, SDK and required firmware |
| `fpkg-cli verify <file.pkg>` | Segment ranges, CNT structure, digests, PlayGo, PFS layout and the CNT header's RSA wrap; it exits non-zero when one fails |
| `fpkg-cli pkg-extract <file.pkg> --output <dir>` | Unpacks every file, `sce_sys` included, into a game folder that builds again |

[faq]: https://github.com/phantomptr/ps5upload/blob/main/FAQ.md
[smp]: https://github.com/drakmor/ShadowMountPlus
[psv]: https://github.com/thanhsondev/PSVIETHOA-FPKG-Builder
[psvlog]: https://github.com/thanhsondev/PSVIETHOA-FPKG-Builder/blob/main/CHANGELOG.md
[fpkgcli]: https://github.com/rdmrocha/fpkg-cli
[ultra]: https://github.com/knutwurst/ps5-ultrapack
[kl]: https://github.com/EchoStretch/kstuff-lite/releases
[ka53]: https://github.com/Soonniicc/kstuff-a53
[bp]: https://github.com/BestPig/BackPork
