self: super: {
  libsigrok = self.libsigrok-sipeed;
  libsigrok-sipeed = super.libsigrok-sipeed.overrideAttrs (
    oldAttrs:
    assert oldAttrs.version == "0.6.0-unstable-2025-12-17";
    {
      version = "0.6.0-unstable-2026-10-27";

      src = self.fetchFromGitHub {
        owner = "sipeed";
        repo = "libsigrok";
        rev = "bf6b346e597d112f48102fe6a7b2318c6d7b49e2";
        hash = "sha256-j0J0A9+aE1S2P02Ly50wIcvf6dZKkfhrMz7GX3gtkZ0=";
      };
    }
  );
}
