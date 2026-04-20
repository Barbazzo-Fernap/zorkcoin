# BIP39 / mnemonic-related git history (reference for porting)

This document lists commits on **`dash/develop`** and **`particl/master`** that relate to **BIP39 mnemonics**, **HD seed phrase handling**, **wallet/RPC/CLI support**, **Qt UI**, and **tests**. It was produced by searching those refs in the local repo (`git remote` names `dash` and `particl`).

## How this was gathered

- **`git log remotes/dash/develop`** and **`git log remotes/particl/master`** with:
  - **`--grep`**: commit messages containing `mnemonic` or `bip39` (case-insensitive)
  - **`-S` / `-G`**: commits whose patches add/remove lines matching mnemonic/BIP39-related strings
  - **Path filters**: e.g. `**/bip39*`, `wallet_mnemonic*.py`, `wallet_upgradetohd.py`
- **Excluded from the main BIP39 lists**: commits that only add **Qt keyboard accelerators** (“mnemonics” in the sense of underlined menu letters), e.g. **bitcoin-core/gui#408** on Particl (`Merge … Add missing mnemonics in menu bar options`). Those are **not** seed phrases.

---

## 1. Dash (`remotes/dash/develop`)

Dash integrates BIP39-style mnemonics with **HD wallet upgrades** (`upgradetohd`), **descriptor wallets**, **MnemonicVerificationDialog** in Qt, and **functional tests** (`wallet_mnemonic.py`, `wallet_mnemonicbits.py`, `wallet_upgradetohd.py`). PBKDF2-SHA512 support appears as a prerequisite for BIP39 seed derivation.

### 1.1 Core wallet / crypto / BIP39 implementation

| Full commit | Short | Description |
|-------------|-------|-------------|
| `e8f84afd3eaeb26bd671485c81eb03a0bb8ccf0c` | e8f84afd3e | refactor: move BIP39 related code to wallet |
| `d3faa8522c9e2ae8c0f59f22b56065b06d6825b9` | d3faa8522c | refactor: use better masks for list of files; add missing bip39.{h,cpp} |
| `2c74ad427d403822f1df66d0848b5d96c4e84faa` | 2c74ad427d | fix: adjust wallet/bip39 accordingly linter comments |
| `4bc0e1f69753cb4cd90163d3c71458f3dbf73857` | 4bc0e1f697 | chore: intentionally introducing wrong formatting to bip39.cpp to trigger CI |
| `bfe2967cedc2a357061ba8343e31b02381ba8a1f` | bfe2967ced | Implement PKCS5_PBKDF2_HMAC_SHA512 (#4665) — used for BIP39 seed stretching |
| `abe84cb9eca336454090b8248659c9fe1cb18a23` | abe84cb9ec | Use GetStrongRandBytes in CMnemonic::Generate |
| `d97ec350f0c9b146285b5f00a890120b6a603146` | d97ec350f0 | feat(wallet): make mnemonic bits tweakable, default to 128 bit / 12 words (#5457) |
| `979ed95b6ee70763c57dc4af899f8b46dafc0e98` | 979ed95b6e | feat: implement mnemonic for descriptor wallets |
| `8eb5d4a0fd2a81a1115fb9f3b85236088b3a520d` | 8eb5d4a0fd | fix: do not reset seed / mnemonic for descriptor wallets in case of encryption |
| `42e80f1f750827b914f41bf862d1daee4a6fd495` | 42e80f1f75 | refactor: add prefix crypted_ for arguments related to crypted mnemonic |
| `c8a6f69c09cccd238953b3bb913d38e6a1d351d1` | c8a6f69c09 | refactor: use args instead gArgs in new mnemonic code |
| `fd3c1eb4b3d6fe06b2b453e10a64362cafec5330` | fd3c1eb4b3 | Simplify mnemonic retrieval |
| `c7e3b46782e07e24e9c2f0d5264bc1f4481771bc` | c7e3b46782 | refactor: SecureString already does zeroeing, remove duplicated code |
| `9531028434fe729488610302aac46df1905f045a` | 9531028434 | security: Store mnemonic words in secure memory |
| `f5d8b744692e3666f69dddefce2285ee429f875b` | f5d8b74469 | fix: avoid extra allocation of secured data in temporary std::string for mnemonic |
| `b847bae1ff23755b0f8114d944f069630f34bb17` | b847bae1ff | fix: restore eager clearing of parsed words and improve secure memory handling |
| `7f53b9fff92cd4e39811cacf9d035ba2f0e847dd` | 7f53b9fff9 | fix: helper ToSeed for mnemonics doesn't loose end of string after 0-characters |
| `c85aa93dd1c6e7bed15293892443752142feb86d` | c85aa93dd1 | fix: follow-up #27068 - apply changes for mnemonic too |
| `d53e65751384251e13537affb418d905c8001065` | d53e657513 | fix(wallet): truncate mnemonic passphrase instead of crashing |
| `b878b1f34029e387bfaacb39a516d698a65888e5` | b878b1f340 | Merge #6570: feat: mnemonic support for descriptor wallets |

### 1.2 Qt GUI (wallet creation, verification dialog, recovery phrase)

| Full commit | Short | Description |
|-------------|-------|-------------|
| `74a222d1612ea92c0c8b1c3d2491731615d49149` | 74a222d161 | Merge #6946: feat: show seed on wallet creation |
| `83946f9be0a3c89607c8f2a207837e969d9e3bbc` | 83946f9be0 | Merge #6946: feat: show seed on wallet creation (duplicate merge record) |
| `77c3aeb128382ebff594f36aa32edd3ec5545cd4` | 77c3aeb128 | qt: Improve wallet creation UI flow |
| `85ae34a786261bf99cc54a8bfcec822d1ad11578` | 85ae34a786 | refactor: move MnemonicVerificationDialog css, drop excessive styling |
| `beef7a30709e694aceebd69356be33e0bc45eebd` | beef7a3070 | Merge #7040: refactor: move MnemonicVerificationDialog css, drop excessive styling |
| `009104c35916c02e89605ddde6375711851ec879` | 009104c359 | fix: return full functionality of Back / Cancel button on mnemonic verification dialog |
| `c24473b99d698b7a4c75b70f5b833824c5e23e96` | c24473b99d | fix: crash in mnemonicverificationdialog by proper using reject() event |
| `e08e29f32b8a6ba2e57065b05db23e8661524096` | e08e29f32b | qt: Fix potential infinite loop and missing include in mnemonic verification |
| `34914f10e4523cee8a15f4affb1c7bb88e534f63` | 34914f10e4 | feat: Add menu option to show recovery phrase for existing wallets |
| `b8b0c1cbe1bb54affebba6215b971182bf0efcf8` | b8b0c1cbe1 | fmt: fix formatting for mnemonicverificatinodialog |
| `1edec05b6c0110288eea37283e0cd95045334af8` | 1edec05b6c | fix: add mnemonicverificationdialog to non-backported list |
| `a0b15cfaed5515aafe242f410a64374cc98582e4` | a0b15cfaed | refactor: Simplify wallet lock state handling in CreateWalletActivity |
| `f79a750c52ae273587405ece7b594329c8ccc0e6` | f79a750c52 | refactor: Move wallet creation dialog styles from C++ to CSS |
| `1a461a0ee2a8c28c29fb66a47bb0e7d85b8e1377` | 1a461a0ee2 | Merge #7127: feat: tidy-up mnemonic dialog by removing useless code and reducing exposure of sensitive data |
| `7d0d5a7ea7ab6c71c47f048f58fa7cfe6b072509` | 7d0d5a7ea7 | Merge #7126: fix: crash when theme is changed if mnemonic dialog has been shown |

### 1.3 RPC / CLI / HD workflow tied to mnemonics

| Full commit | Short | Description |
|-------------|-------|-------------|
| `266aefc544b6453576abb1cdf375d0497dd08adf` | 266aefc544 | feat: sethdseed rpc added. Based on bitcoin#12560 and the newest related changes |
| `48bf7365258a9359a8f5e49dbc6382b2eeb0c084` | 48bf736525 | wallet: Upgrade path for non-HD wallets to HD (#3933) |
| `69c37f4ec2570c85f3e8b668da8bd30400a54e5f` | 69c37f4ec2 | rpc: make sure `upgradetohd` always has the passphrase for `UpgradeToHD` |
| `56898d208525d38bdf645ea04b6de8cdc289222d` | 56898d2085 | feat(rpc/wallet): allow skipping/forcing blockchain rescan on upgradetohd (#4822) |
| `5e99e3f5163a1e81178d22c6568ff817917ba6d9` | 5e99e3f516 | fix(rpc): Improve `upgradetohd` (#5455) |
| `8ef7002679d465f9088fdb8302d5bd1e1f393549` | 8ef7002679 | fix(rpc): Improve `upgradetohd` (#5455) |
| `b19f4635634564a36add8f56767c816c36a27773` | b19f463563 | fix(rpc): return correct error codes in `upgradetohd` rpc |
| `960afcf77f35338544845a9c95526591f9d169aa` | 960afcf77f | feat: upgradetohd return string with futher instructions instead bool |
| `27d20beda8b4d233c1b066510f795c70d7e73664` | 27d20beda8 | Merge #6116: fix: mitigate crashes associated with some upgradetohd edge cases |
| `f5bf5ce77aaf3881a63520abc1e2b7b6088f90a9` | f5bf5ce77a | Merge #6116: fix: mitigate crashes associated with some upgradetohd edge cases |
| `c8ca52a8435055a5ec23b3289823c814ab09bbe7` | c8ca52a843 | feat: remove TODO for enforcing user to use upgradetohd instead upgradewallet |
| `a3f4f570275c7aa8288a4d9d5dd62b9302e2f81a` | a3f4f57027 | fix(qt): include `upgradetohd` into "no history" list (#4832) |
| `9e9ccc6b923ca03698f7812e2e54bd964c9931b8` | 9e9ccc6b92 | fix(qt): include `upgradetohd` into "no history" list (#4832) |
| `8dba6559f64fdd7cc05371433ab3a079f6b8c1f8` | 8dba6559f6 | feat: enable HD wallets by default (#5807) |

### 1.4 Functional / integration tests

| Full commit | Short | Description |
|-------------|-------|-------------|
| `04c8c97c182b478a7891bfe6712de10efae574ef` | 04c8c97c18 | test: move helper get_mnemonic to test_framework/util |
| `0322b7cde257a2bb86a263b398325fd5b0ba2ce5` | 0322b7cde2 | test: ensure determinism of addresses for specific mnemonic |
| `62c4ec136e8a9a24587c0e4bc8a4ae12bb8af9a0` | 62c4ec136e | test: remove duplicated code from wallet_mnemonicbits.py by using helper get_mnemonic |
| `3a8ab8039c3c04d7cd6cda3b68be2ab21c703f5a` | 3a8ab8039c | fix: intermittent error in wallet_mnemonic.py due to different order of descriptors |
| `e636d193d1e992822468dd50ec8c59e6cfa77b12` | e636d193d1 | test: multiple fixes in wallet_mnemonics to fix review comments |
| `4f6be3decad149de9c186c9652bf75ef1ed97bdd` | 4f6be3deca | test: make functional test wallet_mnemonicbits.py works for descriptor wallets |
| `bfacf0933ee989f725383fcb70871168e0c628d3` | bfacf0933e | test: enforce stricter validation of mnemonic passphrase in wallet_upgradetohd |
| `6f841f50f652df49ddf1150d08e16ce37ef21f05` | 6f841f50f6 | test: add more comprehensive testing for mnemonic_passphrase including null character |
| `28012eba37bccbf2bd23899360674261561ff214` | 28012eba37 | test: test \0 for walletpassphrase too for rpc upgradetohd |
| `af4b6182b4eccab763bf9d10e12613a96f36c2cf` | af4b6182b4 | test: make wallet_upgradetohd works for descriptor wallets too |
| `bd589dd6f434c0c6cc8f0c3e2cf299785bad6d07` | bd589dd6f4 | Merge #6763: test: make wallet_upgradetohd.py works with descriptors |
| `1e70ee89a4917d45b3c41f39ba9ac8159f3e4ab7` | 1e70ee89a4 | test: enable --descriptors for wallet_upgradetohd.py |
| `7eaa0cf9ca36c62f6f950ac0f5d8aa9d4843c56d` | 7eaa0cf9ca | refactor: simplify extra arguments wallet_mnemonicbits.py since usehd=1 is default option |
| `dc02da1b28b466fd8f49f6010ed9db8d0e829614` | dc02da1b28 | Merge #6283: fix: do not use extra_args for enforced DashTestFramework arguments |
| `4bd214e7f62ced990d3f8ce59151b3b4c16e5988` | 4bd214e7f6 | test: adjust commentary, ensure cb private key is "inactive" descriptor |
| `c62bea41659b56d365a8e8ea7040af141aba0aa0` | c62bea4165 | feat: create extra spk by default for mobile derivation path of CJ (touches mnemonic test flow) |

### 1.5 Excluded here (same grep, different meaning)

| Full commit | Short | Note |
|-------------|-------|------|
| `9e58f8cd372406ca671d54d00b10a5c78b89b02e` | 9e58f8cd37 | merge bitcoin-core/gui#408: **Qt menu keyboard accelerators**, not BIP39 |
| `96dd1265fcac8c613d9bb34110b102f10b128277` | 96dd1265fc | Large Qt backport merge; includes gui#408 — **mixed**; cherry-pick with care |
| `f9c8136f808aa6faad7f7084cb7c07cb48d53ea6` | f9c8136f80 | Merge bitcoin/bitcoin#22095: **BIP32** test vector — not BIP39 mnemonic code |

---

## 2. Particl (`remotes/particl/master`)

Particl’s tree adds **wallet RPCs** around mnemonics (`generatemnemonic`, `mnemonictoentropy`, `mnemonicfromentropy`, `splitmnemonic`, `combinemnemonic`, `deviceloadmnemonic`), **Qt dialogs** for import/hardware, **wordlists** (including extra languages), and **compile-time toggles** for wordlists.

### 2.1 Excluded (Qt menu “mnemonics”, not seed phrases)

| Full commit | Short | Description |
|-------------|-------|-------------|
| `d3203a99d886177eee9d1f9cd8411e215118a4e6` | d3203a99d8 | Merge bitcoin-core/gui#408: Add missing mnemonics in menu bar options |
| `7c33e3a572b62536566247f237031010bcf4ecb2` | 7c33e3a572 | qt: Add missing mnemonics in menu bar options |

### 2.2 RPC / `particl-wallet` CLI

| Full commit | Short | Description |
|-------------|-------|-------------|
| `cb8ff200ebecd7d4968939312678d9ca6ecbc87d` | cb8ff200eb | rpc: Add mnemonictoentropy and mnemonicfromentropy |
| `4eb22699652221c3c1ac91ac77596bbcf18dc599` | 4eb2269965 | rpc: Add splitmnemonic and combinemnemonic |
| `6f2c35682ef7672e23268609e1a47ff4cb761b27` | 6f2c35682e | particl-wallet generatemnemonic, added help text and tests |
| `99aac02b945e32f8835c2a924bfd621591bfc627` | 99aac02b94 | particl-wallet can generate mnemonics |
| `08b1e3f79292e0a7ed6e894daf391a84c7cc2ef2` | 08b1e3f792 | added deviceloadmnemonic and devicebackup rpc |
| `2bc0165d02864801aa47b9bb61bff18766d86e9e` | 2bc0165d02 | deviceloadmnemonic rpc |
| `760d8a0664b39495bfea323862e676d2b55ef59e` | 760d8a0664 | mnemonic decode command returns detected language |

### 2.3 Core / wordlists / build

| Full commit | Short | Description |
|-------------|-------|-------------|
| `058879f9bd83438df64142607b0ac056b15d6fb8` | 058879f9bd | Make mnemonic code more modular |
| `a2445c7cf5577b2c8377af7f849bd5c5350cd433` | a2445c7cf5 | Normalise mnemonic wordlist |
| `28b5490590a059ba83a3ed3f293b7f3f921e0877` | 28b5490590 | Add Italian and Korean wordlists |
| `bc997ae7ba2086621a9437775e233aff6a983a04` | bc997ae7ba | Add Czech bip39 wordlist |
| `d735e1caa9219520a25edfe4b51ed17773c0ce7d` | d735e1caa9 | Allow bip39 wordlists to be disabled at compile time. Still needs to be added to configure.ac |
| `82178ca6b77dc280b504a4dde9c1f7ee5095e3a5` | 82178ca6b7 | Prevent multiple spaces in seed phrase |
| `fefbd0a958d2d57651c4c8864900b9436fd123d9` | fefbd0a958 | Trim whitespace from mnemonic inputs |

### 2.4 Qt GUI

| Full commit | Short | Description |
|-------------|-------|-------------|
| `64fbd5c4bfa07e70859172972416466d58f958af` | 64fbd5c4bf | Mnemonic import dialog — opens at startup if no account; broad GUI commit |
| `ea496f2c4d1181d1c8614905674f0138db39eb40` | ea496f2c4d | Split mnemonic dialog. [ci skip] |
| `1fb113a78b4b724b7c6e9268f0d3ff63f7ddeb90` | 1fb113a78b | Add help text to qt mnemonic dialog |
| `97843b56a406d0a61f25d554e1d3b686301d1ca0` | 97843b56a4 | Add tooltip to qt mnemonic dialog |
| `babbe45c82bd6f9c219af370d6d2ba91ad0c485d` | babbe45c82 | Filter devices on interface_number, add hardware device tab to qt mnemonic dialog |
| `7041a926a9d7ace7116def91057f5aefbd53ccc0` | 7041a926a9 | Qt: Disable hardware device tab on mnemonic dialog if compiled without hardware support |
| `fff3bd1d8960b8733e88e0b4e4754f42a7f24826` | fff3bd1d89 | Show wallet name in mnemonic dialog |
| `6b662d9d0f86823e4e8b42493cd8ecd4fca830db` | 6b662d9d0f | Simplify mnemonic dialog thread |
| `659ae263a22c38c8a835d96d6c4181eb39c319b2` | 659ae263a2 | Mnemonic dialog delays rescan |
| `20ad0f2162812f5368eb2041631d3568a29690c2` | 20ad0f2162 | qt: Hide progress dialog for createwallet in particl mode. Interferes with the mnemonic dialog |
| `2060ed900b74f4c52de3872bf65dc784c6a091fa` | 2060ed900b | qt: Fixed 'Request payment' after importing mnemonic; unset WALLET_FLAG_BLANK_WALLET |
| `62690ab266206fa0091f8fbeb7b8a90c611f0926` | 62690ab266 | Fixed qt crash when generating address before importing mnemonic |

### 2.5 Tests

| Full commit | Short | Description |
|-------------|-------|-------------|
| `0ee440c0e4f9f12b0f7650caff50986d167a026f` | 0ee440c0e4 | tests: Add test for recover from mnemonic |

### 2.6 Initial / umbrella (may touch many files)

| Full commit | Short | Description |
|-------------|-------|-------------|
| `ceb88b2d9d76d395ea0804cdd3c2c37c78321919` | ceb88b2d9d | Particl — early umbrella import; **-S bip39** hits this commit; review as a baseline, not a single-purpose mnemonic patch |

---

## 3. Porting summary (what matters from each project)

### From **Dash / develop**

- **BIP39 in the wallet layer**: Moving **`bip39.{h,cpp}`** into the wallet, **`CMnemonic`** generation using strong randomness, **entropy/word length options** (12 words default), and **PBKDF2-HMAC-SHA512** for seed derivation.
- **Security hardening**: **SecureString / secure buffers**, avoiding redundant copies, clearing parsed words, **ToSeed** correctness with embedded nulls, **passphrase** handling (truncation vs crash), and **descriptor wallet** paths that must not wipe mnemonic material on encrypt.
- **Qt**: **Mnemonic verification** UI (including **CSS separation**, **Back/Cancel**, **reject/crash** fixes, **theme** interaction), **show seed on create**, and **menu action to reveal recovery phrase** for existing wallets.
- **RPC ecosystem**: **`upgradetohd`** and related **sethdseed** / **HD upgrade** flow is the main CLI/RPC surface Dash uses alongside mnemonics; functional tests **`wallet_mnemonic*.py`** and **`wallet_upgradetohd.py`** encode expected behavior (including **descriptor** and **null-byte** edge cases).
- **Watch out**: Some commits with “mnemonic” in the message refer to **Qt menu accelerators** (gui#408), not BIP39.

### From **Particl / master**

- **RPC surface**: **`mnemonictoentropy` / `mnemonicfromentropy`**, **`splitmnemonic` / `combinemnemonic`**, **`generatemnemonic`** (via `particl-wallet`), and **hardware-related** **`deviceloadmnemonic` / `devicebackup`** — useful references if you want **entropy↔phrase** tooling and **splitting** phrases for storage.
- **Wordlists and normalization**: **Extra language wordlists**, **normalization** of unicode/input, **trimming** whitespace, **optional compile-time disabling** of wordlists.
- **Qt**: **Import dialog** flows, **hardware tab**, **progress dialog** interactions with **createwallet**, and **rescan** timing tied to the mnemonic dialog.
- **Watch out**: Same **gui#408** naming collision for **Qt keyboard mnemonics**; exclude those when porting seed-phrase work.

---

*Generated for porting analysis. Re-run `git log` on updated `dash/develop` and `particl/master` after `git fetch` for the latest history.*
