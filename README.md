# UML patch CI

This project builds and boots x86-64 User-Mode Linux (UML) with a patch
series from the linux-um mailing list. A change can work with one execution
backend or clock mode and fail with another. Each profile gets its own result
and guest console log for reviewers.

## Automatic testing

**Watch linux-um** polls the public-inbox Git archive every 15 minutes. It queues
new single patches, cover letters and first patches of coverless threaded
series. It dispatches **UML CI** when b4 can assemble the complete revision.
Each revision is identified by the root Message-ID. Incomplete series stay
pending for later polls. Unthreaded multipart submissions need a linked thread
before they can be assembled. GitHub can delay scheduled jobs.

The data-only `inbox-state` branch stores the last archive commit, pending
Message-IDs and dispatched Message-IDs. Monitoring starts at the archive tip
recorded at installation. Run **Watch linux-um** manually to poll immediately. Automatic run names show
the first 60 characters of the patch or cover-letter title and a dispatch ID.

A failed apply, build or guest test with a matching diagnostic produces one
plain-text reply preview in the run summary. It includes threading headers,
the base SHA, failed profiles and job links. Checkpatch-only findings stay in
annotations. The preview has no mail transport or delivery credentials.

## Run a series

Open **Actions → UML CI → Run workflow** on `main`. Enter the cover letter's
Message-ID, or the patch's Message-ID for a single patch. The default base is
the current UML maintainer tree's `next` branch. Supply a full commit SHA to
make the base reproducible.

```sh
gh workflow run uml-series.yml -R thehajime/uml-ci -f message_id='MESSAGE-ID' -f patch_title='Short subject'
```

The short title is optional for manual runs.

## Coverage and results

- Fetch one revision from lore with b4 and run the base kernel's checkpatch
  on each mail. Style findings and runtime results have independent jobs.
- Apply the series once. A successful apply supplies the same commits to both
  builds (MMU and NOMMU). An apply failure skips builds and boots. Each boots with
  ptrace and seccomp in normal, basic time-travel, inf-cpu and external
  clock modes (48 profiles across the root filesystems and kernel link modes).
- Exercise signal delivery, monotonic clocks and vDSO clock calls in the guest.
  MMU also runs the kernel's vDSO gettimeofday selftest.
- Open the run summary for links to jobs and the first failed step.
  Artifacts include kernel configurations, build logs and boot consoles.

## Boot profiles

- MMU (Alpine) / ptrace / normal
- MMU (Alpine) / ptrace / basic
- MMU (Alpine) / ptrace / inf-cpu
- MMU (Alpine) / ptrace / ext
- MMU (Alpine) / seccomp / normal
- MMU (Alpine) / seccomp / basic
- MMU (Alpine) / seccomp / inf-cpu
- MMU (Alpine) / seccomp / ext
- MMU (Debian) / ptrace / normal
- MMU (Debian) / ptrace / basic
- MMU (Debian) / ptrace / inf-cpu
- MMU (Debian) / ptrace / ext
- MMU (Debian) / seccomp / normal
- MMU (Debian) / seccomp / basic
- MMU (Debian) / seccomp / inf-cpu
- MMU (Debian) / seccomp / ext
- NOMMU / ptrace / normal
- NOMMU / ptrace / basic
- NOMMU / ptrace / inf-cpu
- NOMMU / ptrace / ext
- NOMMU / seccomp / normal
- NOMMU / seccomp / basic
- NOMMU / seccomp / inf-cpu
- NOMMU / seccomp / ext

## Guest root filesystem

Each guest boots a read-only 32 MiB ext4 image. The MMU image takes BusyBox
and the musl loader from the official Alpine container. NOMMU uses the same
components from `ghcr.io/thehajime/alpine`. Both sources are pinned by digest
in `ci/tools/build.sh`. The image contains a BusyBox shell, our `/init`,
shell tests under `/tests`, and the smoke and vDSO test binaries. MMU also
includes the static vDSO gettimeofday selftest. Init mounts procfs and
powers off the guest after the tests.

The MMU kernel also boots a minimal Debian trixie rootfs with Debian dash,
glibc and its loader from the pinned official slim image. The guest uses
static BusyBox for mount and poweroff and runs the same tests.

## Add a boot test

Use [00-boot.sh](ci/tests/00-boot.sh) as a minimal example. Add a POSIX shell
script to `ci/tests/*.sh`. The build installs it in the guest and init runs
each script in filename order. Return zero for pass or nonzero for failure.
Use shell builtins or call applets through `/bin/busybox`. Look for
`PASS 00-boot.sh` in the boot console.

## TODO

- Integrate series discovery and result reporting with KernelCI.
- Extend guest coverage with UML-relevant kselftests and KUnit suites.

## Test email delivery

Configure repository secrets `SMTP_URL` (e.g. `smtps://smtp.example.org:465`),
`SMTP_USER`, `SMTP_PASSWORD` and `SMTP_FROM` (a sender address authorized by
the SMTP provider). Run **CI report mail test** with a completed **UML CI**
run ID. The workflow sends a plain-text job report to
`thehajime@gmail.com` and shows the message in its summary.

## UML executable linkage

All listed boot profiles run with both dynamic and static UML executables
(48 boot jobs). The build matrix has four jobs: MMU/NOMMU × dynamic/static.
Each build explicitly sets CONFIG_STATIC_LINK and checks the resulting ELF
interpreter header. The report groups results by rootfs and link mode.

Checkpatch warnings appear as annotations. Errors and checkpatch execution
failures fail the checkpatch job.

Boot jobs are grouped into six reusable workflow calls: MMU Alpine, MMU Debian
and NOMMU Alpine, each with dynamic and static UML linkage. Each group runs
eight backend/clock combinations, with individual job logs and results.

Series are assembled from the shared lore archive (all mailing lists) so that
patches copied only to other lists are included. Automatic discovery still
watches linux-um. The root Message-ID, revision and expected patch count
continue to identify and validate the complete series.

## mmap and mremap kselftests

Each boot profile runs the submitted kernel tree's
`tools/testing/selftests/nommu/nommu_mmap_test.c` and
`nommu_mremap_test.c`. Both detect MMU/NOMMU through procfs and select the
matching expectations. Anonymous and file mappings, MAP_FIXED, partial
unmaps, and mremap shrink/growth are covered with page-sized allocations.
Alpine binaries use musl; Debian binaries use glibc.

A fresh guest-only ramfs at `/tmp` supplies writable test files.
Each binary has a 30-second timeout. TAP and the final suite records stay in
the boot console, and `selftests.tsv` is included in each profile artifact.
The summary shows PASS/FAIL/SKIP with passed/failed/skipped case counts.
Exit code 4 is SKIP; failures, timeouts and missing results fail the job.
Older kernel trees without these sources report SKIP for the absent suite.
