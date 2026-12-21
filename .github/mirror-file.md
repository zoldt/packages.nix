---
title: Put {{ env.FILE_NAME }} on the NAS
---
Download `{{ env.FILE_NAME }}` from {{ env.FILE_HOMEPAGE }} and put it in `data/packages/` on the NAS, where hosts fetch it (hash `{{ env.FILE_HASH }}`). Close this once it is there.
