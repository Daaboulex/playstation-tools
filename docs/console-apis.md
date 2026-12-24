# Console services, ports and endpoints

What `pst` talks to on a jailbroken PS5, so a new command starts from here. The port numbers
in [`pst.py`](../pst.py) (`PM_PORT`, `DUMPER_PORT`, `GARLIC_PORT`, `FILE_MANAGER_PORT`, `SHSRV_PORT`,
`FTP_PORT`) are the code's source; this table follows them.

| Service | Port | Login | Started by |
|---|---|---|---|
| Payload Manager (itsPLK) | 8084 | none | the WebKit Autoloader or Y2JB |
| ftpsrv (drakmor) | 2121 | anonymous | pst, through Payload Manager, when a command needs FTP and port 2121 refuses; stopped when the command ends |
| PS5 App Dumper | 8081 | token in its `config.ini` | `pst dumper`, `pst status` reads it when running |
| Garlic SaveMgr | 8082 | none | the `save-` commands |
| ps5-web-file-manager | 8888 | none | `pst y2jb --pkg` |
| shsrv | 2323 | none | `pst temps`; `pst temps --stop` ends it |
| ShadowMountPlus | 10101 | none | the autoload list |
| elfldr | 9021 | none | Y2JB; itsPLK's build accepts connections from the console itself only |
| GoldHEN FTP (PS4) | 2121 | anonymous | GoldHEN |
| GoldHEN payload loader (PS4) | 9090 | none | GoldHEN, when BinLoader is on in its settings; `pst` does not use it |

## Payload Manager, port 8084

Read from version 0.6.3 on 2026-11-02, and from the requests its own web page sends.

- `/version`, `/get_config`, `/sources_list`, `/processes_list`, `/manage:check?filename=`
- `/list_payloads`: an `items` list with `slot`, `path`, `kind` (`repo` or `local`) and
  `filename`; a repository payload adds `id`, `name`, `version` and `source`
- Every call that changes something is a POST with the header `X-PLDMGR-Request: 1`; without
  it the answer is 403 or 405:
  - `/loadpayload:<path>` starts a payload from its folder under `/data/pldmgr/payloads/`
  - `/process_kill?pid=`
  - `/manage:upload?filename=&mode=` with the ELF as the body; `mode` is `new`, `replace` or
    `keep_both`. Payload Manager files an upload under its lowercase name, dropping a trailing
    `_<version>` that starts with a digit or `v` and a digit: `kstuff-fpkg_1.15-dr-test3-stable.elf` goes to
    `local/kstuff-fpkg`, `kstuff-ng_v1.01.elf` to `local/kstuff-ng`, `onionHEN_nightly.elf` to
    `local/onionhen_nightly`, and `onionHEN_nightly-2026-12-05.elf` replaced the file in that same
    slot (seen on 2026-11-28, 2026-12-01 and 2026-12-05).
    `/manage:check` reports the slot. Local uploads stay apart from its repository's payloads
  - `/manage:delete?slot=` removes a payload, local or from the repository
  - `/set_config` with a JSON body changes only the keys it names, such as `AUTOLOAD_LIST`, a
    comma-separated list of slots and `!<ms>` delays
  - `/sources_add?url=` and `/sources_set` add and save payload catalogs; a catalog is a JSON
    file with `name` and a `payloads` list of `name`, `filename`, `url`, `version` and
    `checksum` (sha256)

## PS5 App Dumper, port 8081

- `/api/status` answers while it runs
- `/api/library` lists the installed titles, `/api/devices` the storage targets
- `/api/dumps/fself` (form fields `mount`, `dir`, `folder`, `token`) fake-signs a folder in place

## Garlic SaveMgr, port 8082

- `/api/users`, `/api/saves`
- `/api/mount?idx=`, `/api/unmount`
- `/api/download_file?name=`, `/api/upload_file?name=` with the bytes as the POST body

A save is decrypted and re-encrypted for the console's own account, so a pushed file needs no
re-signing. The game must be closed while its save is mounted.

## ps5-web-file-manager, port 8888

- `/api/pkg-info?path=` reads a package's content ID, title ID and version
- `POST /api/install-pkg` with the form field `paths` (one path per line) installs a package
  from internal storage; the reply carries `task_ids`
- `/api/tasks` lists running tasks; a finished task is dropped from the list

## ShadowMountPlus, port 10101

JSON POST bodies, documented in its `docs/api.md`: `games/info`, `games/mount`,
`games/unmount`, `games/delete` (with `"confirm": true`, then `games/storage/status` until
`completed`), `games/uninstall`, `scan`, `storage`. Only one `.ffpfsc` container mounts at a
time; a second answers status 16, "Device busy". If a new folder in `/data/homebrew` is not
registered, ShadowMountPlus is paused by a title it still counts as running; restarting the
payload rescans.

## shsrv, port 2323

Its connection banner carries the model, the system software version, the SoC and CPU
temperatures and the CPU clock, which `pst temps` reads. It is a root shell with no login.

## FTP, port 2121

Full read and write access to the filesystem. `pst` stages every upload under a temporary
name or folder, checks the size and renames it into place, so a dropped connection never
leaves a half-written file where the console reads it.

## GoldHEN payload loader on a PS4, port 9090

It was seen to accept one connection and then stop listening, so never probe the port: a check
like `port_open` uses that connection up. GoldHEN's issue [#56][goldhen56] reports the same: after
a connection that closed without a payload, the loader hangs until it is restarted in GoldHEN's
settings. Connect once and send the payload on that connection. To ask first whether the loader is
ready, a GoldHEN maintainer names an HTTP `GET /status` in that issue.

[goldhen56]: https://github.com/GoldHEN/GoldHEN/issues/56
