# Development record

Starting revision: `f2c6fe7b25d0bb60d957ef07d1675155211516de` (clean checkout, 2 commits ahead of `origin/main`).

Baseline: the build and `test.sh`, `test-desktop.sh`, `test-places.sh`, `test-hidden.sh`, `test-previews.sh`, `test-devices.sh` and `benchmark.sh` all passed with no existing failures.

Baseline loading times from `test-latency.sh`, median of three runs:

| Entries | First rows | Complete | Longest input stall | Peak memory |
| --- | --- | --- | --- | --- |
| 10,000 | 171 ms | 1.57 s | 132 ms | 58 MiB |
| 100,000 | 1155 ms | 14.99 s | 1145 ms | 135 MiB |

Final loading times from `test-latency.sh`, three runs each:

| Entries | First rows | Complete | Longest input stall | Peak memory |
| --- | --- | --- | --- | --- |
| 10,000 | 62 ms | 93–488 ms | 20–31 ms | 52–89 MiB |
| 100,000 | 31 ms | 1.08–1.52 s | 20–31 ms | 101–104 MiB |

`benchmark.sh`: a search over 10,101 nested entries takes about 3 ms, and copying 128 MiB on one volume takes 6 ms.

| Milestone | Status | Evidence |
| --- | --- | --- |
| 1. Baseline | verified | figures above |
| 2. Responsive browsing | verified | `test-loading.sh`, `test-latency.sh` |
| 3. Tabs, split view, columns | verified | `test-tabs.sh` |
| 4. Transfer engine | verified | `test-transfer.sh` |
| 5. Undo and redo | verified | `test-undo.sh` |
| 6. Preview pane | verified | `test-preview-pane.sh` |
| 7. Archives | verified, except RAR | `test-archives.sh`, `test-archive-ui.sh` |
| 8. Advanced search | verified | `test-search.sh`, `test-search-ui.sh` |
| 9. Bulk rename | verified | `test-rename.sh` |
| 10. Properties and storage | verified | `test-properties.sh`, `test-devices.sh` |
| 11. Desktop integration | verified | `test-integration.sh` |
| 12. Final verification | verified locally | all scripts above, the original scripts and `test-layouts.sh` |

Blocked: no RAR writer was available, so opening RAR files is untested. Creating RAR files and opening encrypted ones are not supported.

Not tested: real removable drives and real remote servers. Devices run on a private UDisks service and shares are simulated.

The final run found `test-properties.sh` hanging now and then. It asked the window to close before the window had seen the end of the permission change, which the application refuses by design. The test now waits.
