import 'package:flutter/foundation.dart';

import '../../shared/copy.dart';

/// A real place on the Journey that the Companion reaches.
///
/// Before it is reached, only its [name] is shown. Once reached, its
/// Postcard shows the photo, [province], [sentences] and [funFact].
@immutable
class Stop {
  const Stop({
    required this.id,
    required this.name,
    required this.province,
    required this.sentences,
    required this.funFact,
    required this.photoCredit,
    this.photoAsset,
  });

  /// A stable id, never shown.
  final String id;

  final String name;
  final String province;

  /// The Postcard photo, or null while it is a placeholder (until #41).
  final String? photoAsset;

  /// Two or three plain sentences about the place.
  final List<String> sentences;

  /// One fun fact about the place.
  final String funFact;

  /// Who took the photo, shown with it.
  final String photoCredit;

  @override
  String toString() => 'Stop($id)';
}

/// The Journey: 4 Stops in Phnom Penh, in route order, the same for every
/// User.
///
/// The names are real. The photos, sentences and fun facts are clearly
/// marked placeholders until the real Stop content lands (#41).
const journeyStops = <Stop>[
  Stop(
    id: 'wat-phnom',
    name: JourneyCopy.watPhnom,
    province: JourneyCopy.phnomPenh,
    sentences: JourneyCopy.placeholderSentences,
    funFact: JourneyCopy.placeholderFunFact,
    photoCredit: JourneyCopy.placeholderPhotoCredit,
  ),
  Stop(
    id: 'royal-palace',
    name: JourneyCopy.royalPalace,
    province: JourneyCopy.phnomPenh,
    sentences: JourneyCopy.placeholderSentences,
    funFact: JourneyCopy.placeholderFunFact,
    photoCredit: JourneyCopy.placeholderPhotoCredit,
  ),
  Stop(
    id: 'national-museum',
    name: JourneyCopy.nationalMuseum,
    province: JourneyCopy.phnomPenh,
    sentences: JourneyCopy.placeholderSentences,
    funFact: JourneyCopy.placeholderFunFact,
    photoCredit: JourneyCopy.placeholderPhotoCredit,
  ),
  Stop(
    id: 'independence-monument',
    name: JourneyCopy.independenceMonument,
    province: JourneyCopy.phnomPenh,
    sentences: JourneyCopy.placeholderSentences,
    funFact: JourneyCopy.placeholderFunFact,
    photoCredit: JourneyCopy.placeholderPhotoCredit,
  ),
];
