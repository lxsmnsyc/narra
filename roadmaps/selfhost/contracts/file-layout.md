---
name: file-layout
version: 2
status: frozen
audience: public
approved: 2026-12-18
defined_by: layout-map
---

# Contract: file-layout

## Purpose

The map from every current file of `selfhost/src`, `selfhost/tests/src`, `scripts/` and `packages/*/src` to its new nested, kebab-case path, and the namespace import alias rule. Used by every child of story `file-layout-restructure`.

## Design

Written by node `layout-map`, for the maintainer to approve before any file moves. Nothing has moved yet. `check-map.py` in `nodes/layout-map/` checks the table under Interface against `git ls-files`: 327 files, each listed once, no two old paths with one new path.

### Naming rules

- A folder is a feature, two or three levels deep (`tools/fmt/`, `check/types/`, `emit/async/`), in kebab-case. A file is named for what it holds inside its feature folder (`tools/fmt/gaps.nra`, `driver/dependencies/resolve.nra`), never with the feature as a prefix (`fmtgaps`, `depresolve`, `emitasync`, `runtimestdfs`, `stdtext`).
- Words in a folder or file name are joined with `-` (`known-limits`, `c-names`, `for-await`). No abbreviations that the old names did not have: `exprs` becomes `expressions`, `stmts` becomes `statements`, `ctors` becomes `constructors`.
- The hub module of a feature stays beside its folder: `tools/fmt.nra` with `tools/fmt/*.nra`. A file and a folder of the same name build and import side by side (checked: `alias/util` and `alias/util/known-limits`). So `narrac/tools/fmt`, `narrac/check/check`, `narrac/driver/driver` keep their paths and only the parts move.
- A feature with one file stays a file in its group (`check/threads.nra`, `emit/simd.nra`). No folder of one.
- The seven groups of `selfhost/src` stay (`syntax`, `check`, `emit`, `runtime`, `std`, `tools`, `driver`). No file changes group, so the move stays behavior-preserving: only module names, and so the C symbol prefixes, change.
- Where `scripts/` already has a feature folder (`std/`, `errors/`, `unicode/`, `differential/`, `linux/`) it stays. The shell scripts keep their path: they are kebab-case already, and `scripts/test.sh`, `scripts/seed-update.sh` and the others are named in CLAUDE.md files, docs and workflows. No row in `scripts/` changes.
- `std/src` is not in the table and keeps its module-path names. `std/src/test__property.nra` is how `std/test/property` is stored (`__` stands for `/`, so `ext__int.nra` is `std/ext/int`). The loader derives the module path from the file name, and a folder tree would need a loader change for no gain. Revisit only if the loader gains nested lookup.
- The flat folder `testdata/` is out of scope (suite folders, not run-together file names).

### What follows the maintainer's other repos

- Feature folders with a descriptive file inside: `compiler/analyze/graph.ts` (seroval), `core/utils/get-descriptive-name.ts` (forgetti) become `check/sharing/slot-stores.nra`, `driver/dependencies/resolve.nra`.
- kebab-case names with whole words.
- Tests mirror the source: `selfhost/tests/src/suites/fmt/` holds the parts of the fmt suite, the way `selfhost/src/tools/fmt/` holds the parts of the formatter. Shared helpers of the runner are under `support/`.
- Left out: `index` files (Narra has no folder import, the hub file beside the folder does that job), a `utils/` folder (`driver/text-helpers.nra` keeps its job in the group that owns it), and renaming `testdata/`.

### Target tree

Only the changed shape is drawn. A leaf is a file `<name>.nra`.

```text
selfhost/src/
  main.nra
  syntax/    ast ast/{dump,ids} lexer literals parser trivia trivia/dump
  check/
    body body/{expressions,statements}
    calls calls/{constructors,parameter-defaults}
    closures closures/values
    const/{eval,functions,std}
    contracts contracts/{operands,refinements}
    declare declare/{dump,scopes}
    generics generics/{async-void,constants,implement-blocks,instances}
    match match/{array-patterns,patterns}
    sharing/{results,slot-stores,writes}
    traits traits/{derive-shape,dynamic,implementations}
    types types/{bounds,dump,fixed-arrays,generator-pairs,resolve,simd,uses}
    async/{await,for-await,generators}
    build-conditions check dead-code effects externs field-shorthand path-ends
    tagged-templates threads unsafe-code unused
  emit/
    async/{for-await,generators,spill,tasks}
    constants constants/values  match match/array-patterns
    assignment-order c-names closures declarations dynamic emit emitter expressions
    externs fixed-arrays generators maps options pointers simd state statements std
    tail-calls traits
  driver/
    build/{c-objects,c-sources,target}
    dependencies/{cache,load,lockfile,locked,resolve}
    diagnostics diagnostics/fixes
    manifest manifest/exports
    workspace workspace/select
    driver hash modules text-helpers version
  runtime/
    core map closure-env test-runner text
    std/{async,async-io,async-loop,bytes,clock,entropy,env,fs,host,int,io,path,process,signal,sized,string,terminal,test,thread}
  std/
    calls
    helpers/{check,emit}
    registry/{builtins,library,prelude,types,values}
    source/text                      (generated, was stdtext.nra)
    modules/{arena,args,array,async,async-io,box,build,bytes,cell,char,copy,coroutine,digest,env,f32,float,fs,hash,int,internal,io,iterator,json,log,map,math,option,path,process,property,ptr,random,range,regex,result,semver,set,shape,signal,simd,sized,string,terminal,test,thread,time,toml,unicode,url}
  tools/
    audit
    changeset changeset/{files,git,log,members,release}
    fmt fmt/{config,doc,expressions,gaps,printer}
    lsp lsp/{cache,json,navigation,server}
    query query/{graph,json,signature,sites,std}

selfhost/tests/src/
  main registry
  support/{context,diff,files,scratch,shell,text-helpers}
  suites/
    bench bootstrap changeset codes dumps edge emit errors exits fix-oracle guide habits
    leaks lsp manifest node-ids packages panics sources spec slot-stores std-tests trivia
    deps deps/{build,git-fixtures,resolve}
    fmt fmt/{comments,doc,run,stable}
    generated generated/unicode-tables
    no-panic no-panic/declaration-generator
    programs programs/copies
    query query/builtins
    runner/{options,tests}

scripts/                             unchanged

packages/http/src/
  body body/state  client cookie error form form/data headers request response server   (public)
  framing message multipart
  check/{cookie,curl,form,kit,main,message,net,send}
packages/websocket/src/
  client message server socket                                                       (public)
  frame handshake session wakeup
  check/{echo,kit,main,raw,server}
packages/yaml/src/
  yaml                                                                               (public)
  scalar writer
  check/{kit,main,reader,round,suite}
```

Notes on single choices:

- `std/modules/<name>.nra` holds what `std<name>.nra` holds now (the `<MODULE>_FUNCS` rows, checks and emitters of one std module). The group folder `std` and the module folder `modules` do not stutter: `narrac/std/modules/fs`.
- `std/source/text.nra` is the generated `stdtext.nra`, a folder of its own so a later split of the generated text has a place.
- `runtime/std/<name>.nra` is generated from `selfhost/runtime/std_<name>.c` with `_` turned into `-` (`std_async_io.c` becomes `runtime/std/async-io.nra`). The rule of `runtimeTarget` in `selfhost/tests/src/generated.nra` changes to match. The four others: `runtime.h` to `runtime/core.nra`, `runtime_map.h` to `runtime/map.nra`, `closure_env.c` to `runtime/closure-env.nra`, `test_runner.c` to `runtime/test-runner.nra`; `runtime/text.nra` is by hand.
- The package test program moves from `checks.nra` to `check/main.nra`, with the other `check*.nra`. The `entry = "checks.run"` line of each package manifest becomes `entry = "check/main.run"` (the examples already use `<package>/main.run`).
- `gendecls.nra` is copied by `scripts/differential.sh` into a scratch package; its path in that script follows the move (`suites/no-panic/declaration-generator.nra`).

### Version 2: the compiler under `compiler/` (maintainer, 2026-12-18)

After every other move of the story, the compiler's folder `selfhost/` becomes `compiler/`, in one rename:

| Old path | New path |
| --- | --- |
| `selfhost/src/` | `compiler/src/` |
| `selfhost/tests/` | `compiler/tests/` |
| `selfhost/runtime/` | `compiler/runtime/` |
| `selfhost/bootstrap.sh`, `selfhost/narra.toml`, `selfhost/CLAUDE.md` | `compiler/bootstrap.sh`, `compiler/narra.toml`, `compiler/CLAUDE.md` |
| `compiler/README.md` | stays |
| `seed/` (the pin, once node `seed-from-release` removed `narrac.c`) | `compiler/seed/` |

The package name stays `narrac`, so module paths (`narrac/check/check`) and imports do not change. Every path under `selfhost/` in the tables above maps to the same path under `compiler/`. Node `layout-compiler-root` does the rename after `seed-from-release`, so no seed is regenerated for it.

## Interface

### Public API of the packages

A module path that users import is a key of `[exports]` in the package's `narra.toml` and is named in the README. These stay at the same file and the same key. They are marked `public` in the Note column.

| Package | Public module paths (unchanged) |
| --- | --- |
| http | `http/body`, `http/client`, `http/cookie`, `http/error`, `http/form`, `http/headers`, `http/request`, `http/response`, `http/server` |
| websocket | `websocket/client`, `websocket/message`, `websocket/server`, `websocket/socket` |
| yaml | `yaml` |

Everything else under `packages/*/src` is private: the `[exports]` table keeps users from importing it. Private modules move freely, so `http/checkcookie` becomes `http/check/cookie`. The README of `http` names only the keys above, so no README path changes. Because the public files stay put, no `[exports]` value changes; only the `entry` line of each manifest does.

### Path map

One row per tracked file. Check it with `python3 roadmaps/selfhost/nodes/layout-map/check-map.py`.

#### `selfhost/src/syntax`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/syntax/ast.nra` | `selfhost/src/syntax/ast.nra` |  |
| `selfhost/src/syntax/astdump.nra` | `selfhost/src/syntax/ast/dump.nra` |  |
| `selfhost/src/syntax/idcheck.nra` | `selfhost/src/syntax/ast/ids.nra` |  |
| `selfhost/src/syntax/lexer.nra` | `selfhost/src/syntax/lexer.nra` |  |
| `selfhost/src/syntax/literals.nra` | `selfhost/src/syntax/literals.nra` |  |
| `selfhost/src/syntax/parser.nra` | `selfhost/src/syntax/parser.nra` |  |
| `selfhost/src/syntax/trivia.nra` | `selfhost/src/syntax/trivia.nra` |  |
| `selfhost/src/syntax/triviadump.nra` | `selfhost/src/syntax/trivia/dump.nra` |  |

#### `selfhost/src/check`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/check/arraypatterns.nra` | `selfhost/src/check/match/array-patterns.nra` |  |
| `selfhost/src/check/asynccheck.nra` | `selfhost/src/check/async/await.nra` |  |
| `selfhost/src/check/asyncgenerators.nra` | `selfhost/src/check/async/generators.nra` |  |
| `selfhost/src/check/asyncvoid.nra` | `selfhost/src/check/generics/async-void.nra` |  |
| `selfhost/src/check/body.nra` | `selfhost/src/check/body.nra` |  |
| `selfhost/src/check/buildconditions.nra` | `selfhost/src/check/build-conditions.nra` |  |
| `selfhost/src/check/calls.nra` | `selfhost/src/check/calls.nra` |  |
| `selfhost/src/check/check.nra` | `selfhost/src/check/check.nra` |  |
| `selfhost/src/check/closures.nra` | `selfhost/src/check/closures.nra` |  |
| `selfhost/src/check/consteval.nra` | `selfhost/src/check/const/eval.nra` |  |
| `selfhost/src/check/constfunctions.nra` | `selfhost/src/check/const/functions.nra` |  |
| `selfhost/src/check/constgenerics.nra` | `selfhost/src/check/generics/constants.nra` |  |
| `selfhost/src/check/conststd.nra` | `selfhost/src/check/const/std.nra` |  |
| `selfhost/src/check/contracts.nra` | `selfhost/src/check/contracts.nra` |  |
| `selfhost/src/check/ctors.nra` | `selfhost/src/check/calls/constructors.nra` |  |
| `selfhost/src/check/deadcode.nra` | `selfhost/src/check/dead-code.nra` |  |
| `selfhost/src/check/declare.nra` | `selfhost/src/check/declare.nra` |  |
| `selfhost/src/check/declsdump.nra` | `selfhost/src/check/declare/dump.nra` |  |
| `selfhost/src/check/deriveshape.nra` | `selfhost/src/check/traits/derive-shape.nra` |  |
| `selfhost/src/check/dynamic.nra` | `selfhost/src/check/traits/dynamic.nra` |  |
| `selfhost/src/check/effects.nra` | `selfhost/src/check/effects.nra` |  |
| `selfhost/src/check/exprs.nra` | `selfhost/src/check/body/expressions.nra` |  |
| `selfhost/src/check/externs.nra` | `selfhost/src/check/externs.nra` |  |
| `selfhost/src/check/fieldshorthand.nra` | `selfhost/src/check/field-shorthand.nra` |  |
| `selfhost/src/check/fixedarrays.nra` | `selfhost/src/check/types/fixed-arrays.nra` |  |
| `selfhost/src/check/forawait.nra` | `selfhost/src/check/async/for-await.nra` |  |
| `selfhost/src/check/funcvalues.nra` | `selfhost/src/check/closures/values.nra` |  |
| `selfhost/src/check/generatorpairs.nra` | `selfhost/src/check/types/generator-pairs.nra` |  |
| `selfhost/src/check/genericimpl.nra` | `selfhost/src/check/generics/implement-blocks.nra` |  |
| `selfhost/src/check/generics.nra` | `selfhost/src/check/generics.nra` |  |
| `selfhost/src/check/implementations.nra` | `selfhost/src/check/traits/implementations.nra` |  |
| `selfhost/src/check/instances.nra` | `selfhost/src/check/generics/instances.nra` |  |
| `selfhost/src/check/match.nra` | `selfhost/src/check/match.nra` |  |
| `selfhost/src/check/operands.nra` | `selfhost/src/check/contracts/operands.nra` |  |
| `selfhost/src/check/paramdefaults.nra` | `selfhost/src/check/calls/parameter-defaults.nra` |  |
| `selfhost/src/check/pathends.nra` | `selfhost/src/check/path-ends.nra` |  |
| `selfhost/src/check/patterns.nra` | `selfhost/src/check/match/patterns.nra` |  |
| `selfhost/src/check/refinements.nra` | `selfhost/src/check/contracts/refinements.nra` |  |
| `selfhost/src/check/resolve.nra` | `selfhost/src/check/types/resolve.nra` |  |
| `selfhost/src/check/scopes.nra` | `selfhost/src/check/declare/scopes.nra` |  |
| `selfhost/src/check/sharedresults.nra` | `selfhost/src/check/sharing/results.nra` |  |
| `selfhost/src/check/sharedwrites.nra` | `selfhost/src/check/sharing/writes.nra` |  |
| `selfhost/src/check/simdtypes.nra` | `selfhost/src/check/types/simd.nra` |  |
| `selfhost/src/check/slotstores.nra` | `selfhost/src/check/sharing/slot-stores.nra` |  |
| `selfhost/src/check/stmts.nra` | `selfhost/src/check/body/statements.nra` |  |
| `selfhost/src/check/taggedtemplates.nra` | `selfhost/src/check/tagged-templates.nra` |  |
| `selfhost/src/check/threadcheck.nra` | `selfhost/src/check/threads.nra` |  |
| `selfhost/src/check/traits.nra` | `selfhost/src/check/traits.nra` |  |
| `selfhost/src/check/typebounds.nra` | `selfhost/src/check/types/bounds.nra` |  |
| `selfhost/src/check/types.nra` | `selfhost/src/check/types.nra` |  |
| `selfhost/src/check/typesdump.nra` | `selfhost/src/check/types/dump.nra` |  |
| `selfhost/src/check/typeuses.nra` | `selfhost/src/check/types/uses.nra` |  |
| `selfhost/src/check/unsafecode.nra` | `selfhost/src/check/unsafe-code.nra` |  |
| `selfhost/src/check/unused.nra` | `selfhost/src/check/unused.nra` |  |

#### `selfhost/src/emit`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/emit/cnames.nra` | `selfhost/src/emit/c-names.nra` |  |
| `selfhost/src/emit/emit.nra` | `selfhost/src/emit/emit.nra` |  |
| `selfhost/src/emit/emitarraypatterns.nra` | `selfhost/src/emit/match/array-patterns.nra` |  |
| `selfhost/src/emit/emitassignorder.nra` | `selfhost/src/emit/assignment-order.nra` |  |
| `selfhost/src/emit/emitasync.nra` | `selfhost/src/emit/async/tasks.nra` |  |
| `selfhost/src/emit/emitasyncgenerators.nra` | `selfhost/src/emit/async/generators.nra` |  |
| `selfhost/src/emit/emitasyncspill.nra` | `selfhost/src/emit/async/spill.nra` |  |
| `selfhost/src/emit/emitclosures.nra` | `selfhost/src/emit/closures.nra` |  |
| `selfhost/src/emit/emitconsts.nra` | `selfhost/src/emit/constants.nra` |  |
| `selfhost/src/emit/emitconstvalues.nra` | `selfhost/src/emit/constants/values.nra` |  |
| `selfhost/src/emit/emitdecls.nra` | `selfhost/src/emit/declarations.nra` |  |
| `selfhost/src/emit/emitdynamic.nra` | `selfhost/src/emit/dynamic.nra` |  |
| `selfhost/src/emit/emitexprs.nra` | `selfhost/src/emit/expressions.nra` |  |
| `selfhost/src/emit/emitexterns.nra` | `selfhost/src/emit/externs.nra` |  |
| `selfhost/src/emit/emitfixed.nra` | `selfhost/src/emit/fixed-arrays.nra` |  |
| `selfhost/src/emit/emitforawait.nra` | `selfhost/src/emit/async/for-await.nra` |  |
| `selfhost/src/emit/emitgenerators.nra` | `selfhost/src/emit/generators.nra` |  |
| `selfhost/src/emit/emitmaps.nra` | `selfhost/src/emit/maps.nra` |  |
| `selfhost/src/emit/emitmatch.nra` | `selfhost/src/emit/match.nra` |  |
| `selfhost/src/emit/emitoptions.nra` | `selfhost/src/emit/options.nra` |  |
| `selfhost/src/emit/emitpointers.nra` | `selfhost/src/emit/pointers.nra` |  |
| `selfhost/src/emit/emitsimd.nra` | `selfhost/src/emit/simd.nra` |  |
| `selfhost/src/emit/emitstate.nra` | `selfhost/src/emit/state.nra` |  |
| `selfhost/src/emit/emitstd.nra` | `selfhost/src/emit/std.nra` |  |
| `selfhost/src/emit/emitstmts.nra` | `selfhost/src/emit/statements.nra` |  |
| `selfhost/src/emit/emittail.nra` | `selfhost/src/emit/tail-calls.nra` |  |
| `selfhost/src/emit/emitter.nra` | `selfhost/src/emit/emitter.nra` |  |
| `selfhost/src/emit/emittraits.nra` | `selfhost/src/emit/traits.nra` |  |

#### `selfhost/src/driver`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/driver/buildtarget.nra` | `selfhost/src/driver/build/target.nra` |  |
| `selfhost/src/driver/cobjects.nra` | `selfhost/src/driver/build/c-objects.nra` |  |
| `selfhost/src/driver/csources.nra` | `selfhost/src/driver/build/c-sources.nra` |  |
| `selfhost/src/driver/depcache.nra` | `selfhost/src/driver/dependencies/cache.nra` |  |
| `selfhost/src/driver/depload.nra` | `selfhost/src/driver/dependencies/load.nra` |  |
| `selfhost/src/driver/deplocked.nra` | `selfhost/src/driver/dependencies/locked.nra` |  |
| `selfhost/src/driver/depresolve.nra` | `selfhost/src/driver/dependencies/resolve.nra` |  |
| `selfhost/src/driver/diagnostics.nra` | `selfhost/src/driver/diagnostics.nra` |  |
| `selfhost/src/driver/driver.nra` | `selfhost/src/driver/driver.nra` |  |
| `selfhost/src/driver/exports.nra` | `selfhost/src/driver/manifest/exports.nra` |  |
| `selfhost/src/driver/fixes.nra` | `selfhost/src/driver/diagnostics/fixes.nra` |  |
| `selfhost/src/driver/hash.nra` | `selfhost/src/driver/hash.nra` |  |
| `selfhost/src/driver/lockfile.nra` | `selfhost/src/driver/dependencies/lockfile.nra` |  |
| `selfhost/src/driver/manifest.nra` | `selfhost/src/driver/manifest.nra` |  |
| `selfhost/src/driver/modules.nra` | `selfhost/src/driver/modules.nra` |  |
| `selfhost/src/driver/textops.nra` | `selfhost/src/driver/text-helpers.nra` |  |
| `selfhost/src/driver/version.nra` | `selfhost/src/driver/version.nra` |  |
| `selfhost/src/driver/workspace.nra` | `selfhost/src/driver/workspace.nra` |  |
| `selfhost/src/driver/workspaceselect.nra` | `selfhost/src/driver/workspace/select.nra` |  |

#### `selfhost/src/tools`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/tools/audit.nra` | `selfhost/src/tools/audit.nra` |  |
| `selfhost/src/tools/changeset.nra` | `selfhost/src/tools/changeset.nra` |  |
| `selfhost/src/tools/changesetfiles.nra` | `selfhost/src/tools/changeset/files.nra` |  |
| `selfhost/src/tools/changesetgit.nra` | `selfhost/src/tools/changeset/git.nra` |  |
| `selfhost/src/tools/changesetlog.nra` | `selfhost/src/tools/changeset/log.nra` |  |
| `selfhost/src/tools/changesetmembers.nra` | `selfhost/src/tools/changeset/members.nra` |  |
| `selfhost/src/tools/changesetrelease.nra` | `selfhost/src/tools/changeset/release.nra` |  |
| `selfhost/src/tools/fmt.nra` | `selfhost/src/tools/fmt.nra` |  |
| `selfhost/src/tools/fmtconfig.nra` | `selfhost/src/tools/fmt/config.nra` |  |
| `selfhost/src/tools/fmtdoc.nra` | `selfhost/src/tools/fmt/doc.nra` |  |
| `selfhost/src/tools/fmtexprs.nra` | `selfhost/src/tools/fmt/expressions.nra` |  |
| `selfhost/src/tools/fmtgaps.nra` | `selfhost/src/tools/fmt/gaps.nra` |  |
| `selfhost/src/tools/fmtprinter.nra` | `selfhost/src/tools/fmt/printer.nra` |  |
| `selfhost/src/tools/lsp.nra` | `selfhost/src/tools/lsp.nra` |  |
| `selfhost/src/tools/lspcache.nra` | `selfhost/src/tools/lsp/cache.nra` |  |
| `selfhost/src/tools/lspnavigation.nra` | `selfhost/src/tools/lsp/navigation.nra` |  |
| `selfhost/src/tools/lspserver.nra` | `selfhost/src/tools/lsp/server.nra` |  |
| `selfhost/src/tools/lspserverjson.nra` | `selfhost/src/tools/lsp/json.nra` |  |
| `selfhost/src/tools/query.nra` | `selfhost/src/tools/query.nra` |  |
| `selfhost/src/tools/querygraph.nra` | `selfhost/src/tools/query/graph.nra` |  |
| `selfhost/src/tools/queryjson.nra` | `selfhost/src/tools/query/json.nra` |  |
| `selfhost/src/tools/querysignature.nra` | `selfhost/src/tools/query/signature.nra` |  |
| `selfhost/src/tools/querysites.nra` | `selfhost/src/tools/query/sites.nra` |  |
| `selfhost/src/tools/querystd.nra` | `selfhost/src/tools/query/std.nra` |  |

#### `selfhost/src/runtime`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/runtime/runtimeclosureenv.nra` | `selfhost/src/runtime/closure-env.nra` |  |
| `selfhost/src/runtime/runtimecore.nra` | `selfhost/src/runtime/core.nra` |  |
| `selfhost/src/runtime/runtimemap.nra` | `selfhost/src/runtime/map.nra` |  |
| `selfhost/src/runtime/runtimestdasync.nra` | `selfhost/src/runtime/std/async.nra` |  |
| `selfhost/src/runtime/runtimestdasyncio.nra` | `selfhost/src/runtime/std/async-io.nra` |  |
| `selfhost/src/runtime/runtimestdasyncloop.nra` | `selfhost/src/runtime/std/async-loop.nra` |  |
| `selfhost/src/runtime/runtimestdbytes.nra` | `selfhost/src/runtime/std/bytes.nra` |  |
| `selfhost/src/runtime/runtimestdclock.nra` | `selfhost/src/runtime/std/clock.nra` |  |
| `selfhost/src/runtime/runtimestddigest.nra` | `selfhost/src/runtime/std/digest.nra` | added by #201 after approval |
| `selfhost/src/runtime/runtimestdentropy.nra` | `selfhost/src/runtime/std/entropy.nra` |  |
| `selfhost/src/runtime/runtimestdenv.nra` | `selfhost/src/runtime/std/env.nra` |  |
| `selfhost/src/runtime/runtimestdfs.nra` | `selfhost/src/runtime/std/fs.nra` |  |
| `selfhost/src/runtime/runtimestdhost.nra` | `selfhost/src/runtime/std/host.nra` |  |
| `selfhost/src/runtime/runtimestdint.nra` | `selfhost/src/runtime/std/int.nra` |  |
| `selfhost/src/runtime/runtimestdio.nra` | `selfhost/src/runtime/std/io.nra` |  |
| `selfhost/src/runtime/runtimestdpath.nra` | `selfhost/src/runtime/std/path.nra` |  |
| `selfhost/src/runtime/runtimestdprocess.nra` | `selfhost/src/runtime/std/process.nra` |  |
| `selfhost/src/runtime/runtimestdsignal.nra` | `selfhost/src/runtime/std/signal.nra` |  |
| `selfhost/src/runtime/runtimestdsized.nra` | `selfhost/src/runtime/std/sized.nra` |  |
| `selfhost/src/runtime/runtimestdstring.nra` | `selfhost/src/runtime/std/string.nra` |  |
| `selfhost/src/runtime/runtimestdterminal.nra` | `selfhost/src/runtime/std/terminal.nra` |  |
| `selfhost/src/runtime/runtimestdtest.nra` | `selfhost/src/runtime/std/test.nra` |  |
| `selfhost/src/runtime/runtimestdthread.nra` | `selfhost/src/runtime/std/thread.nra` |  |
| `selfhost/src/runtime/runtimetestrunner.nra` | `selfhost/src/runtime/test-runner.nra` |  |
| `selfhost/src/runtime/runtimetext.nra` | `selfhost/src/runtime/text.nra` |  |

#### `selfhost/src/std`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/std/builtins.nra` | `selfhost/src/std/registry/builtins.nra` |  |
| `selfhost/src/std/stdarena.nra` | `selfhost/src/std/modules/arena.nra` |  |
| `selfhost/src/std/stdargs.nra` | `selfhost/src/std/modules/args.nra` |  |
| `selfhost/src/std/stdarray.nra` | `selfhost/src/std/modules/array.nra` |  |
| `selfhost/src/std/stdasync.nra` | `selfhost/src/std/modules/async.nra` |  |
| `selfhost/src/std/stdasyncio.nra` | `selfhost/src/std/modules/async-io.nra` |  |
| `selfhost/src/std/stdbox.nra` | `selfhost/src/std/modules/box.nra` |  |
| `selfhost/src/std/stdbuild.nra` | `selfhost/src/std/modules/build.nra` |  |
| `selfhost/src/std/stdbytes.nra` | `selfhost/src/std/modules/bytes.nra` |  |
| `selfhost/src/std/stdcalls.nra` | `selfhost/src/std/calls.nra` |  |
| `selfhost/src/std/stdcell.nra` | `selfhost/src/std/modules/cell.nra` |  |
| `selfhost/src/std/stdchar.nra` | `selfhost/src/std/modules/char.nra` |  |
| `selfhost/src/std/stdcheckhelp.nra` | `selfhost/src/std/helpers/check.nra` |  |
| `selfhost/src/std/stdcopy.nra` | `selfhost/src/std/modules/copy.nra` |  |
| `selfhost/src/std/stdcoroutine.nra` | `selfhost/src/std/modules/coroutine.nra` |  |
| `selfhost/src/std/stddigest.nra` | `selfhost/src/std/modules/digest.nra` |  |
| `selfhost/src/std/stdemithelp.nra` | `selfhost/src/std/helpers/emit.nra` |  |
| `selfhost/src/std/stdenv.nra` | `selfhost/src/std/modules/env.nra` |  |
| `selfhost/src/std/stdf32.nra` | `selfhost/src/std/modules/f32.nra` |  |
| `selfhost/src/std/stdfloat.nra` | `selfhost/src/std/modules/float.nra` |  |
| `selfhost/src/std/stdfs.nra` | `selfhost/src/std/modules/fs.nra` |  |
| `selfhost/src/std/stdhash.nra` | `selfhost/src/std/modules/hash.nra` |  |
| `selfhost/src/std/stdint.nra` | `selfhost/src/std/modules/int.nra` |  |
| `selfhost/src/std/stdinternal.nra` | `selfhost/src/std/modules/internal.nra` |  |
| `selfhost/src/std/stdio.nra` | `selfhost/src/std/modules/io.nra` |  |
| `selfhost/src/std/stditerator.nra` | `selfhost/src/std/modules/iterator.nra` |  |
| `selfhost/src/std/stdjson.nra` | `selfhost/src/std/modules/json.nra` |  |
| `selfhost/src/std/stdlib.nra` | `selfhost/src/std/registry/library.nra` |  |
| `selfhost/src/std/stdlog.nra` | `selfhost/src/std/modules/log.nra` |  |
| `selfhost/src/std/stdmap.nra` | `selfhost/src/std/modules/map.nra` |  |
| `selfhost/src/std/stdmath.nra` | `selfhost/src/std/modules/math.nra` |  |
| `selfhost/src/std/stdoption.nra` | `selfhost/src/std/modules/option.nra` |  |
| `selfhost/src/std/stdpath.nra` | `selfhost/src/std/modules/path.nra` |  |
| `selfhost/src/std/stdprelude.nra` | `selfhost/src/std/registry/prelude.nra` |  |
| `selfhost/src/std/stdprocess.nra` | `selfhost/src/std/modules/process.nra` |  |
| `selfhost/src/std/stdproperty.nra` | `selfhost/src/std/modules/property.nra` |  |
| `selfhost/src/std/stdptr.nra` | `selfhost/src/std/modules/ptr.nra` |  |
| `selfhost/src/std/stdrandom.nra` | `selfhost/src/std/modules/random.nra` |  |
| `selfhost/src/std/stdrange.nra` | `selfhost/src/std/modules/range.nra` |  |
| `selfhost/src/std/stdregex.nra` | `selfhost/src/std/modules/regex.nra` |  |
| `selfhost/src/std/stdresult.nra` | `selfhost/src/std/modules/result.nra` |  |
| `selfhost/src/std/stdsemver.nra` | `selfhost/src/std/modules/semver.nra` |  |
| `selfhost/src/std/stdset.nra` | `selfhost/src/std/modules/set.nra` |  |
| `selfhost/src/std/stdshape.nra` | `selfhost/src/std/modules/shape.nra` |  |
| `selfhost/src/std/stdsignal.nra` | `selfhost/src/std/modules/signal.nra` |  |
| `selfhost/src/std/stdsimd.nra` | `selfhost/src/std/modules/simd.nra` |  |
| `selfhost/src/std/stdsized.nra` | `selfhost/src/std/modules/sized.nra` |  |
| `selfhost/src/std/stdstring.nra` | `selfhost/src/std/modules/string.nra` |  |
| `selfhost/src/std/stdterminal.nra` | `selfhost/src/std/modules/terminal.nra` |  |
| `selfhost/src/std/stdtest.nra` | `selfhost/src/std/modules/test.nra` |  |
| `selfhost/src/std/stdtext.nra` | `selfhost/src/std/source/text.nra` |  |
| `selfhost/src/std/stdthread.nra` | `selfhost/src/std/modules/thread.nra` |  |
| `selfhost/src/std/stdtime.nra` | `selfhost/src/std/modules/time.nra` |  |
| `selfhost/src/std/stdtoml.nra` | `selfhost/src/std/modules/toml.nra` |  |
| `selfhost/src/std/stdtypes.nra` | `selfhost/src/std/registry/types.nra` |  |
| `selfhost/src/std/stdunicode.nra` | `selfhost/src/std/modules/unicode.nra` |  |
| `selfhost/src/std/stdurl.nra` | `selfhost/src/std/modules/url.nra` |  |
| `selfhost/src/std/stdvalues.nra` | `selfhost/src/std/registry/values.nra` |  |

#### `selfhost/src`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/src/main.nra` | `selfhost/src/main.nra` |  |

#### `selfhost/tests/src`

| Old path | New path | Note |
| --- | --- | --- |
| `selfhost/tests/src/bench.nra` | `selfhost/tests/src/suites/bench.nra` |  |
| `selfhost/tests/src/bootstrap.nra` | `selfhost/tests/src/suites/bootstrap.nra` |  |
| `selfhost/tests/src/changeset.nra` | `selfhost/tests/src/suites/changeset.nra` |  |
| `selfhost/tests/src/codes.nra` | `selfhost/tests/src/suites/codes.nra` |  |
| `selfhost/tests/src/context.nra` | `selfhost/tests/src/support/context.nra` |  |
| `selfhost/tests/src/copies.nra` | `selfhost/tests/src/suites/programs/copies.nra` |  |
| `selfhost/tests/src/deps.nra` | `selfhost/tests/src/suites/deps.nra` |  |
| `selfhost/tests/src/depsbuild.nra` | `selfhost/tests/src/suites/deps/build.nra` |  |
| `selfhost/tests/src/depsresolve.nra` | `selfhost/tests/src/suites/deps/resolve.nra` |  |
| `selfhost/tests/src/diff.nra` | `selfhost/tests/src/support/diff.nra` |  |
| `selfhost/tests/src/dumps.nra` | `selfhost/tests/src/suites/dumps.nra` |  |
| `selfhost/tests/src/edge.nra` | `selfhost/tests/src/suites/edge.nra` |  |
| `selfhost/tests/src/emitchecks.nra` | `selfhost/tests/src/suites/emit.nra` |  |
| `selfhost/tests/src/errors.nra` | `selfhost/tests/src/suites/errors.nra` |  |
| `selfhost/tests/src/exits.nra` | `selfhost/tests/src/suites/exits.nra` |  |
| `selfhost/tests/src/files.nra` | `selfhost/tests/src/support/files.nra` |  |
| `selfhost/tests/src/fixoracle.nra` | `selfhost/tests/src/suites/fix-oracle.nra` |  |
| `selfhost/tests/src/fmtcomments.nra` | `selfhost/tests/src/suites/fmt/comments.nra` |  |
| `selfhost/tests/src/fmtdoc.nra` | `selfhost/tests/src/suites/fmt/doc.nra` |  |
| `selfhost/tests/src/fmtrun.nra` | `selfhost/tests/src/suites/fmt/run.nra` |  |
| `selfhost/tests/src/fmtstable.nra` | `selfhost/tests/src/suites/fmt/stable.nra` |  |
| `selfhost/tests/src/fmtsuite.nra` | `selfhost/tests/src/suites/fmt.nra` |  |
| `selfhost/tests/src/gendecls.nra` | `selfhost/tests/src/suites/no-panic/declaration-generator.nra` |  |
| `selfhost/tests/src/generated.nra` | `selfhost/tests/src/suites/generated.nra` |  |
| `selfhost/tests/src/gitfixtures.nra` | `selfhost/tests/src/suites/deps/git-fixtures.nra` |  |
| `selfhost/tests/src/guide.nra` | `selfhost/tests/src/suites/guide.nra` |  |
| `selfhost/tests/src/habits.nra` | `selfhost/tests/src/suites/habits.nra` |  |
| `selfhost/tests/src/leaks.nra` | `selfhost/tests/src/suites/leaks.nra` |  |
| `selfhost/tests/src/lsp.nra` | `selfhost/tests/src/suites/lsp.nra` |  |
| `selfhost/tests/src/main.nra` | `selfhost/tests/src/main.nra` |  |
| `selfhost/tests/src/manifest.nra` | `selfhost/tests/src/suites/manifest.nra` |  |
| `selfhost/tests/src/nodeids.nra` | `selfhost/tests/src/suites/node-ids.nra` |  |
| `selfhost/tests/src/nopanic.nra` | `selfhost/tests/src/suites/no-panic.nra` |  |
| `selfhost/tests/src/packages.nra` | `selfhost/tests/src/suites/packages.nra` |  |
| `selfhost/tests/src/panics.nra` | `selfhost/tests/src/suites/panics.nra` |  |
| `selfhost/tests/src/programs.nra` | `selfhost/tests/src/suites/programs.nra` |  |
| `selfhost/tests/src/query.nra` | `selfhost/tests/src/suites/query.nra` |  |
| `selfhost/tests/src/querybuiltins.nra` | `selfhost/tests/src/suites/query/builtins.nra` |  |
| `selfhost/tests/src/registry.nra` | `selfhost/tests/src/registry.nra` |  |
| `selfhost/tests/src/runneropts.nra` | `selfhost/tests/src/suites/runner/options.nra` |  |
| `selfhost/tests/src/runnertests.nra` | `selfhost/tests/src/suites/runner/tests.nra` |  |
| `selfhost/tests/src/scratch.nra` | `selfhost/tests/src/support/scratch.nra` |  |
| `selfhost/tests/src/shell.nra` | `selfhost/tests/src/support/shell.nra` |  |
| `selfhost/tests/src/slotstores.nra` | `selfhost/tests/src/suites/slot-stores.nra` |  |
| `selfhost/tests/src/sources.nra` | `selfhost/tests/src/suites/sources.nra` |  |
| `selfhost/tests/src/spec.nra` | `selfhost/tests/src/suites/spec.nra` |  |
| `selfhost/tests/src/stdtests.nra` | `selfhost/tests/src/suites/std-tests.nra` |  |
| `selfhost/tests/src/textops.nra` | `selfhost/tests/src/support/text-helpers.nra` |  |
| `selfhost/tests/src/trivia.nra` | `selfhost/tests/src/suites/trivia.nra` |  |
| `selfhost/tests/src/unicodetables.nra` | `selfhost/tests/src/suites/generated/unicode-tables.nra` |  |

#### `scripts`

| Old path | New path | Note |
| --- | --- | --- |
| `scripts/cross-check.sh` | `scripts/cross-check.sh` |  |
| `scripts/differential.sh` | `scripts/differential.sh` |  |
| `scripts/differential/compare-file.sh` | `scripts/differential/compare-file.sh` |  |
| `scripts/differential/narra.toml` | `scripts/differential/narra.toml` |  |
| `scripts/differential/src/main.nra` | `scripts/differential/src/main.nra` |  |
| `scripts/error-index.sh` | `scripts/error-index.sh` |  |
| `scripts/errors/generate.nra` | `scripts/errors/generate.nra` |  |
| `scripts/fmt-comments-exhaustive.sh` | `scripts/fmt-comments-exhaustive.sh` |  |
| `scripts/install-check.sh` | `scripts/install-check.sh` |  |
| `scripts/linux-check.sh` | `scripts/linux-check.sh` |  |
| `scripts/linux/Dockerfile` | `scripts/linux/Dockerfile` |  |
| `scripts/release-build.sh` | `scripts/release-build.sh` |  |
| `scripts/seed-update.sh` | `scripts/seed-update.sh` |  |
| `scripts/std-reference.sh` | `scripts/std-reference.sh` |  |
| `scripts/std/generate.nra` | `scripts/std/generate.nra` |  |
| `scripts/test.sh` | `scripts/test.sh` |  |
| `scripts/unicode/generate.nra` | `scripts/unicode/generate.nra` |  |
| `scripts/wasm-build.sh` | `scripts/wasm-build.sh` |  |

#### `packages/http/src`

| Old path | New path | Note |
| --- | --- | --- |
| `packages/http/src/body.nra` | `packages/http/src/body.nra` | public |
| `packages/http/src/bodystate.nra` | `packages/http/src/body/state.nra` |  |
| `packages/http/src/checkcookie.nra` | `packages/http/src/check/cookie.nra` |  |
| `packages/http/src/checkcurl.nra` | `packages/http/src/check/curl.nra` |  |
| `packages/http/src/checkform.nra` | `packages/http/src/check/form.nra` |  |
| `packages/http/src/checkkit.nra` | `packages/http/src/check/kit.nra` |  |
| `packages/http/src/checkmessage.nra` | `packages/http/src/check/message.nra` |  |
| `packages/http/src/checknet.nra` | `packages/http/src/check/net.nra` |  |
| `packages/http/src/checks.nra` | `packages/http/src/check/main.nra` |  |
| `packages/http/src/checksend.nra` | `packages/http/src/check/send.nra` |  |
| `packages/http/src/client.nra` | `packages/http/src/client.nra` | public |
| `packages/http/src/cookie.nra` | `packages/http/src/cookie.nra` | public |
| `packages/http/src/error.nra` | `packages/http/src/error.nra` | public |
| `packages/http/src/form.nra` | `packages/http/src/form.nra` | public |
| `packages/http/src/formdata.nra` | `packages/http/src/form/data.nra` |  |
| `packages/http/src/framing.nra` | `packages/http/src/framing.nra` |  |
| `packages/http/src/headers.nra` | `packages/http/src/headers.nra` | public |
| `packages/http/src/message.nra` | `packages/http/src/message.nra` |  |
| `packages/http/src/multipart.nra` | `packages/http/src/multipart.nra` |  |
| `packages/http/src/request.nra` | `packages/http/src/request.nra` | public |
| `packages/http/src/response.nra` | `packages/http/src/response.nra` | public |
| `packages/http/src/server.nra` | `packages/http/src/server.nra` | public |

#### `packages/websocket/src`

| Old path | New path | Note |
| --- | --- | --- |
| `packages/websocket/src/checkecho.nra` | `packages/websocket/src/check/echo.nra` |  |
| `packages/websocket/src/checkkit.nra` | `packages/websocket/src/check/kit.nra` |  |
| `packages/websocket/src/checkraw.nra` | `packages/websocket/src/check/raw.nra` |  |
| `packages/websocket/src/checks.nra` | `packages/websocket/src/check/main.nra` |  |
| `packages/websocket/src/checkserver.nra` | `packages/websocket/src/check/server.nra` |  |
| `packages/websocket/src/client.nra` | `packages/websocket/src/client.nra` | public |
| `packages/websocket/src/frame.nra` | `packages/websocket/src/frame.nra` |  |
| `packages/websocket/src/handshake.nra` | `packages/websocket/src/handshake.nra` |  |
| `packages/websocket/src/message.nra` | `packages/websocket/src/message.nra` | public |
| `packages/websocket/src/server.nra` | `packages/websocket/src/server.nra` | public |
| `packages/websocket/src/session.nra` | `packages/websocket/src/session.nra` |  |
| `packages/websocket/src/socket.nra` | `packages/websocket/src/socket.nra` | public |
| `packages/websocket/src/wakeup.nra` | `packages/websocket/src/wakeup.nra` |  |

#### `packages/yaml/src`

| Old path | New path | Note |
| --- | --- | --- |
| `packages/yaml/src/checkkit.nra` | `packages/yaml/src/check/kit.nra` |  |
| `packages/yaml/src/checkreader.nra` | `packages/yaml/src/check/reader.nra` |  |
| `packages/yaml/src/checkround.nra` | `packages/yaml/src/check/round.nra` |  |
| `packages/yaml/src/checks.nra` | `packages/yaml/src/check/main.nra` |  |
| `packages/yaml/src/checksuite.nra` | `packages/yaml/src/check/suite.nra` |  |
| `packages/yaml/src/scalar.nra` | `packages/yaml/src/scalar.nra` |  |
| `packages/yaml/src/writer.nra` | `packages/yaml/src/writer.nra` |  |
| `packages/yaml/src/yaml.nra` | `packages/yaml/src/yaml.nra` | public |


### Import alias rule

**Not applied (maintainer, 2026-12-15, later the same day):** the aliases stay PascalCase as they are (`import * as Arrays from "std/array"`). camelCase would have been the convention for a TypeScript-like language, but the rewrite is dropped. Nodes `import-aliases-compiler` and `import-aliases-std-docs` are dropped. The table below is kept as a record only.

Approved by the maintainer on 2026-12-15 as drafted: plural aliases for type names and keywords, `byteStrings` for `std/bytes`, hub files beside their folders, the whole repo (testdata, goldens, docs, SPEC.md, skills, website) in this story, package check files in `check/` with `entry = "check/main.run"`. `bytes` is a built-in type, not a keyword. The compiler's hint for a type-name alias must suggest the alias of this table (it suggests `bytess` today); `import-aliases-compiler` changes it.

Maintainer, 2026-12-15. A namespace import uses a lowercase alias named after the module, as in Node and TypeScript: `import * as regex from "std/regex"`, not `Regexes`, `Arrays`, `Str` or `Options`. The alias is the last segment of the module path. Exceptions follow below. Named imports (`import { Cell } from "std/cell"`) and package imports (`import { Request } from "http/request"`) are not aliases and do not change. A package module imported as a namespace follows the same rule: `import * as request from "http/request"`.

Rules:

1. One alias for a module in the whole repo, in code, docs, SPEC.md, testdata, the guide, skills and generated reference pages. No `Str` in one file and `Strings` in another.
2. A module name that is a type name or keyword cannot be used. The compiler rejects a type name with `the import alias int is also a type name; rename it, for example import * as ints from "std/int"`, and the parser rejects the keywords `test` and `async` (`expected a name, found "test"`). These take the plural: `ints`, `strings`, `chars`, `tests`, `asyncs`, `i8s`, `i16s`, `i32s`, `u8s`, `u16s`, `u32s`, `u64s`, `f32s`. `std/bytes` takes `byteStrings`, because the plural rule gives `bytess`.
3. A module with a multi-word name gets a camelCase alias: `std/fixedarray` is `fixedArray`, `std/cstring` is `cString`. `std/test/property` is `property`. A module under `std/internal/` or `std/ext/` has no module name of its own, so its alias is the lowercase feature word and the module word in camelCase: `internalThread` for `std/internal/thread`, `extInt` for `std/ext/int`. Today these are used by `std/src` and a few tests only.
4. A local variable, parameter or pattern binding that has the name of an alias in scope must be renamed, not the alias: `path` becomes `filePath`, `random` becomes `generator`, `set` becomes `members`, `array` becomes `items`, `map` becomes `entries`. Narra accepts the shadowing (no error at the binding: tested), but then `path.join(path, "a")` fails with `there are no method calls; call a module function such as Module.join(value, ...)`, because the local wins. The compiler finds every clash; nothing silent changes meaning. Names that are common locals (`path`, `result`, `random`, `set`, `map`, `array`, `url`, `args`) are the likely clashes.

All aliases (module -> alias):

| Module | Alias |
| --- | --- |
| `std/args` | `args` |
| `std/arena` | `arena` |
| `std/array` | `array` |
| `std/async` | `asyncs` |
| `std/atomic` | `atomic` |
| `std/box` | `box` |
| `std/build` | `build` |
| `std/bytes` | `byteStrings` |
| `std/cell` | `cell` |
| `std/channel` | `channel` |
| `std/char` | `chars` |
| `std/coroutine` | `coroutine` |
| `std/cstring` | `cString` |
| `std/digest` | `digest` |
| `std/env` | `env` |
| `std/f32` | `f32s` |
| `std/fixedarray` | `fixedArray` |
| `std/float` | `float` |
| `std/fs` | `fs` |
| `std/hash` | `hash` |
| `std/i16` | `i16s` |
| `std/i32` | `i32s` |
| `std/i8` | `i8s` |
| `std/int` | `ints` |
| `std/io` | `io` |
| `std/iterator` | `iterator` |
| `std/json` | `json` |
| `std/log` | `log` |
| `std/map` | `map` |
| `std/math` | `math` |
| `std/net` | `net` |
| `std/option` | `option` |
| `std/parallel` | `parallel` |
| `std/path` | `path` |
| `std/process` | `process` |
| `std/ptr` | `ptr` |
| `std/random` | `random` |
| `std/range` | `range` |
| `std/regex` | `regex` |
| `std/result` | `result` |
| `std/semver` | `semver` |
| `std/set` | `set` |
| `std/shape` | `shape` |
| `std/shared` | `shared` |
| `std/signal` | `signal` |
| `std/simd` | `simd` |
| `std/string` | `strings` |
| `std/template` | `template` |
| `std/terminal` | `terminal` |
| `std/test` | `tests` |
| `std/test/property` | `property` |
| `std/thread` | `thread` |
| `std/time` | `time` |
| `std/toml` | `toml` |
| `std/u16` | `u16s` |
| `std/u32` | `u32s` |
| `std/u64` | `u64s` |
| `std/u8` | `u8s` |
| `std/unicode` | `unicode` |
| `std/url` | `url` |

Type-name check, with the compiler of this branch (`out/narrac check`): `string`, `int`, `char`, `bytes`, `i8` to `i32`, `u8` to `u64` and `f32` are rejected as aliases. `std/bool` does not exist. `float`, `array`, `map`, `set`, `option`, `result`, `range`, `box`, `cell`, `shape` and every other name in the table compile. `std/float` is not a type name (the type is `f64`), so `float` stays.

## What follows the move

Found with grep on this branch. Every item is in the scope of a child of the story.

Paths and module names:

- Imports `narrac/<group>/<name>` in `selfhost/src` and `selfhost/tests/src`, and `testrunner/<name>` in the runner (every row of the table; the compiler reports an unknown module for each one missed). Package-internal imports `<package>/<name>` in `packages/*/src`.
- `packages/{http,websocket,yaml}/narra.toml`: the `entry = "checks.run"` line. Prose in the same files names no moved path.
- `CLAUDE.md` (Compiler layout and Std lines: `src/std/std<module>.nra`, `stdtext.nra`, `runtime*.nra`, `diagnostics.nra`), `selfhost/CLAUDE.md` (the same, plus the lines on `stdlib.nra`, `stdcalls.nra`, `emitstd.nra`, `stdcheckhelp.nra`, `stdemithelp.nra`, `runtimetext.nra`, `astdump.nra`, `src/driver/diagnostics.nra`, `LAYOUT_SAMPLES` in `sources.nra`). `roadmaps/selfhost/CLAUDE.md` names no moved path.
- `seed/README.md`: names scripts only; check after the move. `seed/narrac.c` is regenerated by `sh scripts/seed-update.sh`, never edited (symbol prefixes change).
- `compiler/README.md`, `SPEC.md`, `DECISIONS.md`, `bench/README.md`, `bench/BASELINE.md`, `editors/textmate/README.md`, `docs/reference/errors.md` and `docs/guide/` where they name a moved file. Re-run grep for `selfhost/src/`, `selfhost/tests/src`, and the old bare file names (`fmtgaps`, `stdtext`, `depresolve`, ...).
- Comments in the moved sources that name a sibling file (`stdasync.nra`, `emitasync.nra`, `stdsimd.nra`, `stdlib.nra`, `selfhost/tests/src/fmtstable.nra` and others). grep each old file name, with and without `.nra`.
- `scripts/release-build.sh` lines 18 and 199 to 201: `selfhost/src/driver/version.nra` stays at that path, so no change. `scripts/differential.sh` line 7 and 89, `scripts/differential/narra.toml` line 2, `scripts/differential/src/main.nra` line 3: `selfhost/tests/src/gendecls.nra` becomes `selfhost/tests/src/suites/no-panic/declaration-generator.nra`; the copy keeps its target name or is renamed with it.
- `scripts/std/generate.nra`, `scripts/errors/generate.nra`, `scripts/unicode/generate.nra`: they write `docs/reference/` and `std/src/internal__unicode.nra`; they name no moved file except through comments. Re-check by grep.
- Test runner, by file: `generated.nra` (the header table, `runtimeTarget`, the paths `selfhost/src/runtime/<name>.nra` and `selfhost/src/std/stdtext.nra`, the generated header text and the golden text they write), `codes.nra` (walks `selfhost/src`), `slotstores.nra` (reads `selfhost/src/check/slotstores.nra`), `packages.nra` lines 89 and 90 (`query ... def` cases with golden paths), `fmtcomments.nra`, `sources.nra` (lists folders, not files), `registry.nra` (suite description text).
- Generated files: `selfhost/src/runtime/*.nra` and `selfhost/src/std/stdtext.nra` are regenerated with `--suite generated --update` after the generator rule changes, then moved with `git mv`; their header comment names the old path. `unicodetables.nra` and `testdata/unicode/mini/tables.out` name `scripts/unicode/` (unchanged).
- Goldens that print module names or paths: `testdata/**/*.err` and `.out` that show `narrac/...` or `selfhost/...` (grep found none that name a moved `narrac/` module in testdata; `testdata/workspaces/commands_basic/steps` and `manifest_find_nested/start` name `selfhost/src` and `packages/*/src` folders, check them). The `pkgdump` goldens may list module paths of fixture packages only.
- Roadmap briefs and contracts of open nodes that name moved files (orchestrator updates them): `roadmaps/selfhost/GOAL.md`, `contracts/{emitter,fmt-doc,fmt-printer,fmt-trivia,fmt-trivia.change-request,guide-samples,targets}.md`, and the briefs under `nodes/` that list `owns:` paths in `selfhost/src` (grep `owns` after the move).

Import aliases (rule above):

- About 3700 namespace imports (`import * as <Name> from`) in 1375 files: `selfhost/src` and `selfhost/tests` (206), `packages` (42) and `examples` (3), `std/src` and `std/tests` (56), `bench` (8), `scripts` (4), `testdata` (843), `docs` (81), `SPEC.md`, `DECISIONS.md`, `compiler/README.md`, `skills/narra`, `website`, `roadmaps` (19). The alias is also the prefix of every call (`Str.length`), so each use site changes with the import, in code blocks of docs and the guide as well.
- Generated pages: `docs/reference/std/*.md` carry `import * as <Alias> from "std/..."` in each page, written by `scripts/std/generate.nra`. Change the generator, then regenerate.
- Goldens whose text shows an alias in a message or fix (`Str.length`, `Arrays.length`, in `.err` and `.fmt`): grep `testdata` for the old aliases after the move.
- Compiler messages that spell an alias for the user: `use Array.length(x) or Str.length(x)` and `call a module function such as Module.join(value, ...)`, `convert it, for example with Int.toString`, and the fix text `import * as strings from "std/string"`. They should name the new aliases.
- Local clashes: see the count in `nodes/layout-map/outcome.md` (about 440 bindings in 79 files, upper bound).
