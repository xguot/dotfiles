# Pixel Termux shell configuration, managed with GNU Stow.
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# Doom editor commands
export PATH="$HOME/.local/bin:$HOME/.config/emacs/bin:$PATH"

# Keep device-local settings outside the repository.
[ ! -r "$HOME/.config/dotfiles-private/shell.sh" ] || . "$HOME/.config/dotfiles-private/shell.sh"
