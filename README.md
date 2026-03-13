# find-release

Find which GitHub release contains a specific pull request.

## Prerequisites

- [GitHub CLI (`gh`)](https://cli.github.com/) installed and authenticated

## Usage

```bash
./find-release.sh <owner/repo> <pr-number>
```

### Example

```bash
$ ./find-release.sh vllm-project/vllm 34454
Looking up merge commit for PR #34454 in vllm-project/vllm...
Merge commit: fd267bc7b7cd3d001ac5a893eacb9e56ff256822

Fetching releases and checking which ones contain this commit...

Releases containing PR #34454:
  - v0.17.0
  - v0.17.1

Earliest release: v0.17.0
```

## How it works

1. Uses the GitHub API to get the merge commit SHA of the PR
2. Fetches the repo's releases (up to 50 most recent)
3. Uses the GitHub compare API to check if each release tag contains the merge commit
4. Reports all matching releases and identifies the earliest one

No local clone of the target repository is needed.

## License

MIT
