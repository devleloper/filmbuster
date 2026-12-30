import '../models/movie_fact.dart';

/// Offline spoiler-free production facts for the six bundled Blender Foundation
/// demo films, used in Demo mode without any network calls.
List<MovieFact> demoMovieFactsFor(int? movieId, {String languageCode = 'en'}) {
  if (movieId == null) return const [];
  final isRu = languageCode.toLowerCase().startsWith('ru');
  final table = isRu ? _ruFacts : _enFacts;
  return table[movieId] ?? const [];
}

const Map<int, List<MovieFact>> _ruFacts = {
  10378: [
    MovieFact(
      text:
          'Мультфильм Big Buck Bunny был создан полностью с помощью открытого 3D-пакета Blender в рамках проекта Peach.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Для рендеринга финальных кадров использовалась ферма из сотен компьютеров, работавших круглосуточно.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Вся картина, включая исходные 3D-сцены и текстуры, распространяется по свободной лицензии Creative Commons.',
      source: 'tmdb',
    ),
  ],
  45745: [
    MovieFact(
      text:
          'Sintel (проект Durian) создавался интернациональной командой из художников и разработчиков Blender в Амстердаме.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Мультфильм впервые вышел в формате 4K DCP для демонстрации в цифровых кинотеатрах по всему миру.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Режиссёром короткометражки выступил Колин Леви, а музыку написал композитор Ян Моргенштерн.',
      source: 'tmdb',
    ),
  ],
  133701: [
    MovieFact(
      text:
          'Tears of Steel объединяет живую актёрскую съёмку на улицах Амстердама со сложными 3D-спецэффектами.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Во время работы над фильмом разработчики Blender создали встроенный трекер движения камеры.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Сценарий и постановка принадлежат режиссёру Яну Хьюберту, снявшему фильм в формате 4K.',
      source: 'tmdb',
    ),
  ],
  9761: [
    MovieFact(
      text:
          'Elephants Dream (2006) стал первым в истории открытым короткометражным 3D-фильмом Blender Foundation.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Премьера картины прошла в амстердамском кинотеатре Ketelhuis перед тысячами зрителей и разработчиков.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Все модели персонажей, скрипты анимации и звуковые дорожки были открыты для свободного изучения.',
      source: 'tmdb',
    ),
  ],
  358332: [
    MovieFact(
      text:
          'Cosmos Laundromat стал пилотным фильмом амбициозного проекта Gooseberry от Blender Institute.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Для симуляции шерсти и ткани в фильме разработчики значительно усовершенствовали рендер-движок Cycles.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Лента была удостоена ряда наград на международных фестивалях компьютерной графики и анимации.',
      source: 'tmdb',
    ),
  ],
  593048: [
    MovieFact(
      text:
          'Короткометражка Spring (2019) была создана для тестирования Blender 2.8 и нового интерфейса Eevee.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Атмосферу горного леса художники прорабатывали вручную, вдохновляясь классической 2D-анимацией.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Режиссёром и автором сценария фильма выступил Энди Горалчик.',
      source: 'tmdb',
    ),
  ],
};

const Map<int, List<MovieFact>> _enFacts = {
  10378: [
    MovieFact(
      text:
          'Big Buck Bunny was produced entirely with the open-source 3D suite Blender under Project Peach.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Its final frames were rendered on a distributed farm working around the clock across Europe.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'The film and all of its original 3D assets were released openly under a Creative Commons license.',
      source: 'tmdb',
    ),
  ],
  45745: [
    MovieFact(
      text:
          'Sintel (Project Durian) was crafted in Amsterdam by an international team of artists and Blender developers.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'The short film shipped in 4K DCP format so independent cinemas worldwide could screen it natively.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Directed by Colin Levy, featuring an original orchestral score composed by Jan Morgenstern.',
      source: 'tmdb',
    ),
  ],
  133701: [
    MovieFact(
      text:
          'Tears of Steel blends live-action footage filmed in Amsterdam with photorealistic 3D visual effects.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'During production, Blender engineers built a full camera motion-tracking pipeline directly into the tool.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Written and directed by Ian Hubert and mastered in 4K for theatrical projection.',
      source: 'tmdb',
    ),
  ],
  9761: [
    MovieFact(
      text:
          'Elephants Dream (2006) was the world’s first open-source animated short produced by the Blender Foundation.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'It premiered at the Ketelhuis cinema in Amsterdam before an audience of filmmakers and developers.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Every character rig, lighting setup, and audio stem was published openly for artists to study and remix.',
      source: 'tmdb',
    ),
  ],
  358332: [
    MovieFact(
      text:
          'Cosmos Laundromat served as the pilot film for Blender Institute’s ambitious Gooseberry project.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Simulating realistic wool, cloth, and atmospheric light drove major upgrades to the Cycles renderer.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'The short earned recognition across international animation and visual effects festivals.',
      source: 'tmdb',
    ),
  ],
  593048: [
    MovieFact(
      text:
          'Spring (2019) was created as the flagship showcase for Blender 2.8 and its real-time Eevee viewport.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Artists painted and sculpted its misty alpine setting with strong inspiration from hand-drawn animation.',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Written and directed by Andy Goralczyk at the Blender Animation Studio in Amsterdam.',
      source: 'tmdb',
    ),
  ],
};
