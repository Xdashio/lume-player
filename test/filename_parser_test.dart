import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/filename_parser.dart';

void main() {
  const cases = <String, ParsedName>{
    // Cases listed in docs/10.
    'Movie.Name.2024.1080p.mkv': ParsedName(title: 'Movie Name', year: 2024),
    'Show.S02E05.mkv': ParsedName(title: 'Show', season: 2, episode: 5),
    'show 2x05.mkv': ParsedName(title: 'show', season: 2, episode: 5),
    // More cases.
    'The.Office.US.S02E03.720p.WEB-DL.x264-GROUP.mkv': ParsedName(
      title: 'The Office US',
      season: 2,
      episode: 3,
    ),
    'Doctor.Who.2005.S01E01.Rose.1080p.mkv': ParsedName(
      title: 'Doctor Who',
      year: 2005,
      season: 1,
      episode: 1,
    ),
    'Blade.Runner.2049.2017.2160p.UHD.BluRay.mkv': ParsedName(
      title: 'Blade Runner 2049',
      year: 2017,
    ),
    '1917.2019.1080p.mkv': ParsedName(title: '1917', year: 2019),
    '2001 A Space Odyssey (1968).mkv': ParsedName(
      title: '2001 A Space Odyssey',
      year: 1968,
    ),
    '[SubsPlease] Frieren - 05 (1080p) [ABCD1234].mkv': ParsedName(
      title: 'Frieren',
      episode: 5,
    ),
    'Breaking_Bad_s5e14_Ozymandias.avi': ParsedName(
      title: 'Breaking Bad',
      season: 5,
      episode: 14,
    ),
    'Some Movie (2019) [1080p] BluRay x265.mp4': ParsedName(
      title: 'Some Movie',
      year: 2019,
    ),
    'Show Name - Season 2 Episode 10.mkv': ParsedName(
      title: 'Show Name',
      season: 2,
      episode: 10,
    ),
    '/home/sam/Videos/Inception.mkv': ParsedName(title: 'Inception'),
    r'C:\Movies\Up.2009.mkv': ParsedName(title: 'Up', year: 2009),
    'Game.of.Thrones.S08E01E02.mkv': ParsedName(
      title: 'Game of Thrones',
      season: 8,
      episode: 1,
    ),
    'Spider-Man.No.Way.Home.2021.HDRip.mkv': ParsedName(
      title: 'Spider-Man No Way Home',
      year: 2021,
    ),
    'Dune Part Two 2160p WEB-DL.mkv': ParsedName(title: 'Dune Part Two'),
    'my holiday video.mp4': ParsedName(title: 'my holiday video'),
    '1917.mkv': ParsedName(title: '1917'),
    // The names on a real Recent page (V-01).
    'Captain.America.The.First.Avenger.2011.PROPER.REMASTERED.'
        '1080p.BluRay.x265.mkv': ParsedName(
      title: 'Captain America The First Avenger',
      year: 2011,
    ),
    'Spider-Man.Homecoming.2017.WEBRip.1080p.x264.EAC3.ITA.ENG.SUB.'
        'ITA.ENG-Lula.mkv': ParsedName(
      title: 'Spider-Man Homecoming',
      year: 2017,
    ),
    'The Odyssey (2026) IMAX 1080p BluRay 10bit HEVC [Hindi-Tamil-Telugu '
        'AMZN DDP 5.1 + English AAC 5.1] x265 (PSA-4kHdHub).mkv': ParsedName(
      title: 'The Odyssey',
      year: 2026,
    ),
    'Captain.America.Civil.War.2016.PROPER.REMASTERED.1080p.BluRay.x265.mkv':
        ParsedName(title: 'Captain America Civil War', year: 2016),
    'Movie.Name.REMASTERED.IMAX.mkv': ParsedName(title: 'Movie Name'),
    'Severance.S02.E04.mkv': ParsedName(
      title: 'Severance',
      season: 2,
      episode: 4,
    ),
    'Movie.1080p.1920x1080.mkv': ParsedName(title: 'Movie'),
    'Mr.Robot.s01e10.eps1.9.zer0-day.avi': ParsedName(
      title: 'Mr Robot',
      season: 1,
      episode: 10,
    ),
  };

  for (final entry in cases.entries) {
    test(entry.key, () => expect(parseFileName(entry.key), entry.value));
  }
}
