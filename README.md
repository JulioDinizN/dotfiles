Dotfiles are managed with **chezmoi** and **zinit**.

Quick start on a new Mac (replace the repo URL):

```bash
curl -fsSL https://raw.githubusercontent.com/<user>/<repo>/main/scripts/bootstrap.sh | bash -s -- \
  --repo https://github.com/<user>/<repo>.git
```

What the bootstrap script does:
- Installs Homebrew (if missing) and minimal base packages (`git`, `chezmoi`).
- Initializes chezmoi from the provided repo and applies dotfiles to `$HOME`.
- Runs `brew bundle` if a `Brewfile` is present (either in `$HOME` or the chezmoi source).
- Installs zinit (if missing) and updates Powerlevel10k + plugins.

Flags you might use:
- `--branch <name>` pick a non-main branch.
- `--ssh` use SSH instead of HTTPS when cloning.
- `--no-bundle` skip `brew bundle`.
- `--no-zinit` skip plugin fetch.
- `--force-apply` pass `--force` to `chezmoi apply`.

Plugins managed by zinit:
- zsh-users/zsh-syntax-highlighting
- zsh-users/zsh-completions
- zsh-users/zsh-autosuggestions

Theme: Powerlevel10k

Tools installed via Homebrew (via Brewfile or manual list):
- zoxide
- fzf
- fzf-tab
- eza (better ls)
- thefuck
- bat (better cat)
- fd (find files)
- ripgrep `rg`
- jq
- pass (password manager for credentials)

<!-- Potential additions: fzf-git, tmux, tldr -->
