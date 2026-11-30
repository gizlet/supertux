"""The upstream SuperTux source release, including its bundled dependencies."""

load("@gizlet_os//third_party:pinned_files.bzl", "pinned_files_extension")

SUPERTUX_ARCHIVE = "SuperTux-v0.7.0.1-Source.tar.gz"

supertux = pinned_files_extension(
    name = "supertux",
    files = {
        SUPERTUX_ARCHIVE: [
            "https://github.com/SuperTux/supertux/releases/download/v0.7.0.1/" + SUPERTUX_ARCHIVE,
            "c3a3813bc57b8267960e4fcc33afe5f5cb468abe2a288fe58da4f288d0d7442c",
        ],
    },
    doc = "Provides the pinned SuperTux source release.",
)
