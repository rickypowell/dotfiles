#!/bin/zsh

echo "\x1b[1;36mInstalling Homebrew...\x1b[0m"

brew install stow 
# Starship command line prompt
brew install starship
# Neovim install
brew install nvim
# Lua lsp
brew install lua-language-server
# Tree-sitter
brew install tree-sitter
# Tree-sitter cli; to verify, `tree-sitter --version`
npm install --global tree-sitter-cli
# Install Helix; post-modern text editor
brew install helix
# Python language servers and formatter for Helix
brew install ty
brew install ruff
brew install python-lsp-server
brew install pipx
if ! command -v jedi-language-server &> /dev/null; then
    pipx install jedi-language-server
fi
# Install ripgrep for grep search in Telescope
brew install ripgrep
# Install fd for `find` search in Telescope
brew install fd
# GitHub command-line interface
brew install gh
# GitLab command-line interface
brew install glab
# install Ghostty
brew install --cask ghostty
# install delta
brew install git-delta
# install lazygit
brew install lazygit
# install terminal fonts used by Ghostty
if ! brew list --cask font-blex-mono-nerd-font &> /dev/null; then
    brew install --cask font-blex-mono-nerd-font
fi

if ! brew list --cask font-dm-mono &> /dev/null; then
    brew install --cask font-dm-mono
fi
# install zig with zvm (skip if already installed)
if ! command -v zvm &> /dev/null; then
    curl https://www.zvm.app/install.sh | bash
fi
# install bun
# refer: https://bun.sh/
brew install oven-sh/bun/bun
# install terraform
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
# install aws
brew install awscli
# install tree
brew install tree
# install Ollama
brew install ollama
# install opencode
# Install via the official script instead of Homebrew: the Homebrew build is
# ad-hoc code-signed, so Xcode's MCP server refuses it ("agent isn't approved
# to use Xcode's tools") and re-prompts after every update. The official
# installer ships a Developer ID signed binary (TeamIdentifier 5NZ4Q7NXJ4).
# refer: https://opencode.ai/docs/
if ! command -v opencode &> /dev/null; then
    curl -fsSL https://opencode.ai/v2/install | bash
    # Validate the installed binary is properly code-signed. The installer
    # writes to ~/.opencode/bin and only updates PATH in shell rc files (not in
    # this shell), so verify that path directly.
    opencode_bin="$HOME/.opencode/bin/opencode"
    if [[ ! -x "$opencode_bin" ]]; then
        echo "\x1b[1;33mopencode: binary not found at $opencode_bin after install.\x1b[0m"
    elif ! codesign --verify "$opencode_bin" 2>/dev/null; then
        echo "\x1b[1;33mopencode: codesign verification failed.\x1b[0m"
    else
        opencode_team="$(codesign -dv "$opencode_bin" 2>&1 | sed -n 's/^TeamIdentifier=//p')"
        if [[ -n "$opencode_team" && "$opencode_team" != "not set" ]]; then
            echo "\x1b[32mopencode: code-signed (TeamIdentifier=$opencode_team).\x1b[0m"
        else
            echo "\x1b[1;33mopencode: ad-hoc signed (no TeamIdentifier); Xcode MCP may reject it.\x1b[0m"
        fi
    fi
fi
# install xcbeautify
brew install xcbeautify
# xcodebuild MCP
brew tap getsentry/xcodebuildmcp
brew install xcodebuildmcp
# xcode-build-server for nvim plugin xcodebuild.nvim
brew install xcode-build-server
# install pnpm
brew install pnpm
# install glow for markdown previews
brew install glow
# install go lang for regols
brew install golang
# install herdr terminal workspace manager for AI coding agents
brew install herdr
brew install herdr-app
# install pi coding agent
brew install pi-coding-agent
# install Splash engine
brew install incoai/tap/splash

# macOS only
if [[ "$OSTYPE" == "darwin"* ]]; then
    # AeroSpace: https://github.com/nikitabobko/AeroSpace
    brew install --cask nikitabobko/tap/aerospace

    # JankyBorders: https://github.com/FelixKratz/JankyBorders
    brew tap FelixKratz/formulae
    brew install borders
fi

echo "\x1b[1;36mRestow...\x1b[0m"

stow --restow starship
stow --restow nvim
stow --restow helix
stow --restow ghostty
stow --restow opencode
stow --restow agents
stow --restow amp
stow --restow herdr
stow --restow herdr-app
stow --restow pi
# Rex is in beta as of 10-29-2026
# There is not `brew install` as this point in time
stow --restow rex
# lazygit resolves its config dir with os.UserConfigDir(), which is
# ~/Library/Application Support/lazygit on macOS unless XDG_CONFIG_HOME is set.
# Stowing alone is not enough - `export XDG_CONFIG_HOME="$HOME/.config"` must be
# in ~/.zshrc or lazygit ignores this config. Verify with:
#   lazygit --print-config-dir
stow --restow lazygit
if [[ -z "$XDG_CONFIG_HOME" ]]; then
    echo "\x1b[1;33mXDG_CONFIG_HOME is unset - lazygit will ignore ~/.config/lazygit. Add 'export XDG_CONFIG_HOME=\"\$HOME/.config\"' to ~/.zshrc.\x1b[0m"
fi

# macOS only
if [[ "$OSTYPE" == "darwin"* ]]; then
    stow --restow aerospace
fi
