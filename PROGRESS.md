# Development record

Starting revision: `f2c6fe7b25d0bb60d957ef07d1675155211516de` (clean checkout, 2 commits ahead of `origin/main`).

Baseline: the build and `test.sh`, `test-desktop.sh`, `test-places.sh`, `test-hidden.sh`, `test-previews.sh`, `test-devices.sh` and `benchmark.sh` all passed with no existing failures.

Baseline loading times from `test-latency.sh`, median of three runs:

| Entries | First rows | Complete | Longest input stall | Peak memory |
| --- | --- | --- | --- | --- |
| 10,000 | 171 ms | 1.57 s | 132 ms | 58 MiB |
| 100,000 | 1155 ms | 14.99 s | 1145 ms | 135 MiB |

| Milestone | Status | Evidence |
| --- | --- | --- |
| 1. Baseline | verified | figures above |
| 2. Responsive browsing | pending | |
| 3. Tabs, split view, columns | pending | |
| 4. Transfer engine | pending | |
| 5. Undo and redo | pending | |
| 6. Preview pane | pending | |
| 7. Archives | pending | |
| 8. Advanced search | pending | |
| 9. Bulk rename | pending | |
| 10. Properties and storage | pending | |
| 11. Desktop integration | pending | |
| 12. Final verification | pending | |
