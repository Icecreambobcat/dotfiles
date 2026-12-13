#!/bin/bash
# Maintenance:
# - Fresh clone: initialise the submodules with `git submodule update --init`,
#   then run ./link.sh to populate the Gitignored curated/ directory.
#   Add ~/.config/raycast-skills/curated in Raycast Settings → AI → Skills.
# - Rerun ./link.sh after editing the skills array below or to restore
#   missing links.
# - No rerun is needed for ordinary submodule updates. The links point
#   directly to the skill directories, so file changes are visible immediately.
# - If upstream moves or renames a skill, update its path below and rerun.
#   If the name is unchanged, unlink the stale symlink in curated/ first;
#   the script refuses to overwrite conflicting paths.
set -euo pipefail
cd "$(dirname "$0")"

skills=(
    avoid-ai-writing

    anthropic/skills/{docx,pdf,pptx,xlsx}
    anthropic/skills/{frontend-design,mcp-builder,skill-creator,webapp-testing}

    cloudflare/skills/{cf-cli,cloudflare,frameworks-on-cloudflare,web-perf}
    cloudflare/skills/{workers-best-practices,workers-development,workers-profiling,wrangler}

    openai/skills/.curated/{gh-address-comments,gh-fix-ci,jupyter-notebook}
    openai/skills/.curated/{openai-docs,security-best-practices}

    superpowers/skills/{receiving-code-review,systematic-debugging,verification-before-completion}
)

fail() { echo "$*" >&2; exit 1; }

# Check the entire selection before changing any links.
[[ ! -L curated ]] || fail "Refusing to manage a symlinked curated directory"
names=()
for src in "${skills[@]}"; do
    name=${src##*/}
    [[ -f "$src/SKILL.md" ]] || fail "Missing $src/SKILL.md; check submodules"
    [[ " ${names[*]-} " != *" $name "* ]] || fail "Duplicate skill: $name"
    names+=("$name")
    dst=curated/$name
    if [[ -e $dst || -L $dst ]]; then
        [[ -L $dst && $(readlink "$dst") == "../$src" ]] || fail "Conflict: $dst"
    fi
done

mkdir -p curated
for src in "${skills[@]}"; do
    dst=curated/${src##*/}
    [[ -L $dst ]] || ln -s "../$src" "$dst"
done

# Prune only links to our collections, never real files or directories.
for dst in curated/*; do
    [[ -L $dst ]] || continue
    [[ " ${names[*]} " != *" ${dst##*/} "* ]] || continue
    case $(readlink "$dst") in
        ../avoid-ai-writing|../anthropic/skills/*|../cloudflare/skills/*|../openai/skills/*|../superpowers/skills/*) unlink "$dst" ;;
    esac
done

# Add this folder directly in Raycast Settings → AI → Skills.
echo "${#skills[@]} skills linked in $PWD/curated"
