"""Keep local state reachable when mise replaces a Stow directory link."""

from collections import defaultdict
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


root = Path(__file__).resolve().parents[1]
home = Path.home()


def managed_links():
    # Ask mise which groups are active on this host. Don't walk ignored files
    # (credentials, sessions, node_modules) or other projects' configurations.
    status = subprocess.check_output([sys.argv[1], "dot", "status", "--json"], cwd=root)
    for entry in json.loads(status)["files"]:
        origin = entry["origin"]
        if origin["config_root"] != str(root) or not origin["source"]:
            continue
        source = Path(origin["source"])
        target = Path(entry["target"]).expanduser()
        if entry["mode"] == "symlink":
            yield target, source
        elif entry["mode"] == "symlink-each" and target == home:
            files = subprocess.check_output(["git", "ls-files", "-z"], cwd=source)
            for name in os.fsdecode(files).split("\0")[:-1]:
                yield home / name, source / name


def unfold(link):
    # Stage the immediate children, including local-only files. Never copy or
    # move private data. A nested link is expanded only along a managed path.
    source = link.resolve(strict=True)
    with tempfile.TemporaryDirectory(dir=link.parent) as tmp:
        staged = Path(tmp) / link.name
        staged.mkdir(mode=0o700)
        for child in source.iterdir():
            (staged / child.name).symlink_to(child)
        link.unlink()
        try:
            staged.rename(link)
        except OSError:
            link.symlink_to(source)
            raise


# Several groups can share a parent. For example, Stow may have linked all
# of ~/.config to ghostty/.config before mise added its own config fragment.
sources = defaultdict(set)
directory_links = set()
for target, source in managed_links():
    if source.is_dir():
        directory_links.add(target)
    for _ in target.relative_to(home).parts:
        sources[target].add(source)
        target, source = target.parent, source.parent

for target, candidates in sources.items():
    # An earlier unfold may have staged this link, to local files next to ours.
    staged = {parent / target.name for parent in sources.get(target.parent, ())}
    if target.is_symlink() and target.resolve() not in candidates | staged:
        sys.exit(f"Refusing to replace unrelated link {target} -> {os.readlink(target)}")

# Unfold parents first. Doing so can create links to nested directories.
# A target whose source is a directory is meant to stay a link.
for directory in sorted(sources.keys() - directory_links):
    if directory.is_symlink() and directory.is_dir():
        unfold(directory)
