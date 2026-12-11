# Team

## Owners (solo)

| Area | Owner | Reviewer |
|---|---|---|
| core/api | Rauan Aldaniyazov | self-review |
| core/storage | Rauan Aldaniyazov | self-review |
| core/ui | Rauan Aldaniyazov | self-review |
| features/auth | Rauan Aldaniyazov | self-review |
| features/catalogue | Rauan Aldaniyazov | self-review |
| features/collection | Rauan Aldaniyazov | self-review |
| features/settings | Rauan Aldaniyazov | self-review |
| features/profile | Rauan Aldaniyazov | self-review |
| features/about | Rauan Aldaniyazov | self-review |
| tests | Rauan Aldaniyazov | self-review |
| release | Rauan Aldaniyazov | self-review |

## Workflow

Solo: feature branches, PRs with self-review description, squash merge to main.

## Decisions (with owner)

- Auth is fake (no /auth/login on MockAPI); token path ready for real backend. — Rauan
- Catalogue client built without SecureStore so it cannot leak the token (R9). — Rauan
- Timeout 10s in ApiClient.defaultTimeout, single place (defence task 3). — Rauan
- ModelParseException carries resource.field for R15; TypeError has no JSON key so field is the position in the payload. — Rauan
- buildDependencies lives in lib/main.dart, the composition root (R19); core/dependencies.dart keeps only the Dependencies class and ApiClientFactory. Tests build their own Dependencies with fakes. — Rauan
- Provider: watch in build, read in callbacks, select on CollectionBadge (R18 + defence task 9). — Rauan
- Settings read before runApp to avoid theme flash (R20). — Rauan
- Cache only on NoConnectionException; 500/404 is a real answer (R30). — Rauan
- Photo copied to documents, path in SharedPreferences (R32). — Rauan
- MockAPI basePath is empty; resource is /meat-plans (through 'a', not 'e'). — Rauan

## Contributions

Solo, all commits by Rauan Aldaniyazov <rauanaldaniazov@gmail.com>. See `git shortlog -sn` for the output.

`git shortlog -sne HEAD` on 2026-12-09:

```
    16  RR <rauanaldaniazov@gmail.com>                                   (feature commits)
    14  m0nkrus1 <123803126+m0nkrus1@users.noreply.github.com>           (PR merge commits, GitHub web UI)
```
