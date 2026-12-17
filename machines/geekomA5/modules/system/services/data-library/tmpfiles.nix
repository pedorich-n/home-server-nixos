{
  lib,
  tmpfilesLib,
  storageLib,
  ...
}:
let
  storeRoot = storageLib.storePath "data-library";
  externalRoot = storageLib.externalDataset "data-library";

  foldersToCreate = lib.map (folder: "${storeRoot}/${folder}") [
    # keep-sorted start
    "" # storeRoot itself
    "audiobookshelf"
    "audiobookshelf/config"
    "audiobookshelf/metadata"
    "cwa"
    "cwa/config"
    "jellyfin"
    "jellyfin/config"
    "mousehole"
    "prowlarr"
    "prowlarr/config"
    "qbittorrent"
    "qbittorrent/config"
    "radarr"
    "radarr/config"
    "recyclarr"
    "recyclarr/config"
    "sabnzbd"
    "sabnzbd/config"
    "shelfmark"
    "shelfmark/config"
    "sonarr"
    "sonarr/config"
    "trawl"
    # keep-sorted end
  ];

  foldersToCreateExternal = lib.map (folder: "${externalRoot}/${folder}") [
    # keep-sorted start
    "downloads"
    "downloads/torrent"
    "downloads/torrent/complete"
    "downloads/torrent/complete/audiobooks"
    "downloads/torrent/complete/books"
    "downloads/torrent/complete/movies"
    "downloads/torrent/complete/music"
    "downloads/torrent/complete/others"
    "downloads/torrent/complete/prowlarr"
    "downloads/torrent/complete/tv"
    "downloads/torrent/incomplete"
    "downloads/usenet"
    "downloads/usenet/complete"
    "downloads/usenet/complete/audiobooks"
    "downloads/usenet/complete/books"
    "downloads/usenet/complete/movies"
    "downloads/usenet/complete/music"
    "downloads/usenet/complete/prowlarr"
    "downloads/usenet/complete/tv"
    "downloads/usenet/incomplete"
    "ingest"
    "ingest/books"
    "media"
    "media/audiobooks"
    "media/books"
    "media/movies"
    "media/music"
    "media/tv"
    "share"
    # keep-sorted end
  ];

in
{
  systemd.tmpfiles.settings."90-data-library-create" = lib.mkMerge [
    (tmpfilesLib.createFoldersUsingDefaultRule foldersToCreate)
    (tmpfilesLib.createFoldersUsingDefaultMediaRule foldersToCreateExternal)
  ];
}
