# Fork CI

The `Fork Android checkpoint` workflow compiles the modern variant, runs the
Samsung capability regression tests, produces a universal debug APK using the
bundled bundletool, and verifies its signature, ZIP integrity and SHA-256.
The APK includes the fused Ubuntu filesystem feature when bundletool builds the
universal package. The workflow uploads test/build reports and APK provenance,
not the binary. This is deliberate: the upstream notices identify proprietary
native components and a Samsung SDK whose downstream redistribution terms need
review. Do not treat a successful build as a distributable product.

The initial fork's Actions may be disabled by GitHub. Enable them from the
repository's Actions tab. A subsequent push to fork/development runs this
workflow. Manual dispatch requires the workflow to exist on the default
branch. If fork/development is made the default branch, manual dispatch works
without merging changes into the preserved upstream master branch.

The inherited upstream release, tagging, wrapper publication and issue-closing
workflows are removed from fork/development to avoid using upstream credentials,
publishing accidental releases or closing legitimate bug reports. Master remains
untouched. Do not run its upstream release workflows in this fork.

The first CI build intentionally keeps the upstream package ID to isolate build
variables. It uses a per-run debug certificate, not a stable release key. Do not
uninstall the upstream APK. We need an independent package identity and a reviewed
dependency strategy before distributing a side-by-side gaming build.

Local runner (requires JDK 17, Android SDK 36, NDK 27.3.13750724, CMake 3.22.1,
Android build-tools 34.0.0, Gradle wrapper and access to upstream dependencies):
```bash
bash tools/fork-checkpoint.sh
```

## Compiler memory correction

Runs 47546465667 (attempt 2) and 47551457616 both reached
`:app:compileModernDebugKotlin`, then failed with
`java.lang.OutOfMemoryError: GC overhead limit exceeded`. Our original
script incorrectly overrode the upstream 4 GiB Kotlin heap with 3 GiB.

The runner now has 8 GiB Kotlin heap, 4 GiB Gradle heap, two Gradle workers,
disabled project parallelism, and an additional 8 GiB of swap. The script
keeps the daemon between targeted tests and bundling, stops it before
bundletool, logs resource availability, and does not silently fall back
to another compiler execution mode. These settings are an initial
resource budget, not a claim of a verified successful build.
