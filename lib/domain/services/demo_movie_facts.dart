import '../models/movie_fact.dart';

/// Concise offline spoiler-free facts for the six bundled Blender Foundation
/// demo films, shown in Demo mode without any network calls.
List<MovieFact> demoMovieFactsFor(int? movieId, {String languageCode = 'en'}) {
  if (movieId == null) return const [];
  final isRu = languageCode.toLowerCase().startsWith('ru');
  final table = isRu ? _ruFacts : _enFacts;
  return table[movieId] ?? const [];
}

const Map<int, List<MovieFact>> _ruFacts = {
  10378: [
    MovieFact(
      text: 'Создан целиком в открытом 3D-пакете Blender (проект Peach).',
      source: 'wikipedia',
    ),
    MovieFact(
      text:
          'Финальные кадры рендерились на распределённой ферме круглые сутки.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Все сцены и текстуры открыты по лицензии Creative Commons.',
      source: 'tmdb',
    ),
  ],
  45745: [
    MovieFact(
      text: 'Создан в Амстердаме международной командой проекта Durian.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Вышел в формате 4K DCP для показов в цифровых кинотеатрах.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Режиссёр — Колин Леви · музыка — Ян Моргенштерн.',
      source: 'tmdb',
    ),
  ],
  133701: [
    MovieFact(
      text: 'Сочетает живые съёмки в Амстердаме с 3D-спецэффектами.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Ради этого фильма в Blender появился трекер движения камеры.',
      source: 'wikipedia',
    ),
    MovieFact(text: 'Режиссёр и сценарист — Ян Хьюберт (4K).', source: 'tmdb'),
  ],
  9761: [
    MovieFact(
      text: 'Первый в истории открытый 3D-фильм Blender Foundation (2006).',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Премьера прошла в амстердамском кинотеатре Ketelhuis.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Все модели персонажей и звук доступны для свободного изучения.',
      source: 'tmdb',
    ),
  ],
  358332: [
    MovieFact(
      text: 'Пилотный фильм проекта Gooseberry от Blender Institute.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Симуляция шерсти и ткани заметно прокачала рендер Cycles.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Отмечен на международных фестивалях компьютерной анимации.',
      source: 'tmdb',
    ),
  ],
  593048: [
    MovieFact(
      text: 'Создан в 2019 году для демонстрации Blender 2.8 и Eevee.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Художники вдохновлялись атмосферой классической 2D-анимации.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Режиссёр и автор сценария — Энди Горалчик.',
      source: 'tmdb',
    ),
  ],
};

const Map<int, List<MovieFact>> _enFacts = {
  10378: [
    MovieFact(
      text: 'Made entirely with open-source Blender under Project Peach.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Rendered around the clock on a distributed European farm.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'All original 3D scenes are released under Creative Commons.',
      source: 'tmdb',
    ),
  ],
  45745: [
    MovieFact(
      text: 'Crafted in Amsterdam by the international Project Durian team.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Shipped in 4K DCP for independent cinemas worldwide.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Directed by Colin Levy · score by Jan Morgenstern.',
      source: 'tmdb',
    ),
  ],
  133701: [
    MovieFact(
      text: 'Blends live-action Amsterdam footage with 3D visual effects.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Production added full camera motion tracking into Blender.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Written and directed by Ian Hubert in 4K.',
      source: 'tmdb',
    ),
  ],
  9761: [
    MovieFact(
      text:
          'The first open-source animated short by Blender Foundation (2006).',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Premiered at the Ketelhuis cinema in Amsterdam.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Every rig, lighting setup, and audio stem was published openly.',
      source: 'tmdb',
    ),
  ],
  358332: [
    MovieFact(
      text: 'Pilot film for Blender Institute’s Gooseberry project.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Cloth and wool simulation drove major Cycles renderer upgrades.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Recognized at international animation and VFX festivals.',
      source: 'tmdb',
    ),
  ],
  593048: [
    MovieFact(
      text: 'Created in 2019 as the flagship showcase for Blender 2.8 & Eevee.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Inspired by the atmosphere of classic hand-drawn animation.',
      source: 'wikipedia',
    ),
    MovieFact(
      text: 'Written and directed by Andy Goralczyk in Amsterdam.',
      source: 'tmdb',
    ),
  ],
};
