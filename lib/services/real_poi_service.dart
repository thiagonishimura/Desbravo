import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../core/utils/geo_utils.dart';
import '../models/tourist_spot.dart';

class RealPoiService {
  /// Base de dados pré-carregada com marcos históricos reais do Brasil (especialmente Belém/PA e grandes capitais)
  /// Isso garante que mesmo offline o usuário tenha pontos 100% autênticos e reais!
  static final List<TouristSpot> curatedRealSpots = [
    // --- BELÉM DO PARÁ (Região do usuário) ---
    TouristSpot(
      id: 'belem_bosque_rodrigues_alves',
      name: 'Bosque Rodrigues Alves',
      category: 'Natureza',
      latitude: -1.4304,
      longitude: -48.4578,
      shortHistory:
          'Inaugurado em 1883 no auge do Ciclo da Borracha e inspirado no Bois de Boulogne de Paris. É um pedaço preservado de floresta amazônica primária de 15 hectares em plena área urbana de Belém.',
      funFact:
          'Possui árvores centenárias com mais de 50 metros de altura, como sumaúmas e castanheiras, além de cavernas artificiais com nascentes de água pura.',
      xpReward: 200,
      iconEmoji: '🌳',
    ),
    TouristSpot(
      id: 'belem_basilica_nazare',
      name: 'Basílica Santuário de Nazaré',
      category: 'Arquitetura',
      latitude: -1.4526,
      longitude: -48.4764,
      shortHistory:
          'Erguida a partir de 1909 no local histórico onde o caboclo Plácido encontrou a imagem da Virgem de Nazaré em 1700. É o coração do Círio de Nazaré, a maior procissão religiosa do Brasil.',
      funFact:
          'Seus vitrais franceses e mosaicos de mármore italiano foram desenhados inspirados na Basílica de São Paulo Extramuros em Roma.',
      xpReward: 250,
      iconEmoji: '⛪',
    ),
    TouristSpot(
      id: 'belem_theatro_da_paz',
      name: 'Theatro da Paz',
      category: 'Cultural',
      latitude: -1.4533,
      longitude: -48.4952,
      shortHistory:
          'Inaugurado em 1878, é um dos mais luxuosos teatros de ópera neoclássicos do Brasil. Construído com a riqueza da exploração da borracha amazônica na Praça da República.',
      funFact:
          'O lustre central de cristal francês pesa mais de uma tonelada e o piso do foyer é feito de madeiras nobres amazônicas encaixadas sem um único prego.',
      xpReward: 300,
      iconEmoji: '🎭',
    ),
    TouristSpot(
      id: 'belem_forte_do_presepio',
      name: 'Forte do Presépio (Castelo)',
      category: 'Histórico',
      latitude: -1.4547,
      longitude: -48.5044,
      shortHistory:
          'Fundado por Francisco Caldeira Castelo Branco em 12 de janeiro de 1616, marco zero do nascimento da cidade de Belém e da colonização portuguesa da Amazônia.',
      funFact:
          'Os canhões originais de bronze e ferro ainda estão voltados para a Baía do Guajará, de onde repeliam corsários ingleses e holandeses.',
      xpReward: 350,
      iconEmoji: '🏰',
    ),
    TouristSpot(
      id: 'belem_mercado_ver_o_peso',
      name: 'Mercado Ver-o-Peso',
      category: 'Histórico',
      latitude: -1.4530,
      longitude: -48.5020,
      shortHistory:
          'Criado em 1625 como posto de fiscalização tributária da Coroa Portuguesa ("Haver-o-Peso"). Hoje é a maior feira livre a céu aberto da América Latina e símbolo cultural paraense.',
      funFact:
          'A famosa estrutura metálica do mercado de peixe foi inteiramente pré-fabricada na Inglaterra e montada na orla de Belém em 1901.',
      xpReward: 250,
      iconEmoji: '🐟',
    ),
    TouristSpot(
      id: 'belem_mangal_das_garcas',
      name: 'Parque Mangal das Garças',
      category: 'Natureza',
      latitude: -1.4645,
      longitude: -48.5042,
      shortHistory:
          'Parque ecológico de 40.000 m² à beira do rio Guamá, revitalizando a antiga área portuária e preservando a rica biodiversidade de pássaros e flora amazônica.',
      funFact:
          'Possui o maior borboletário da América do Sul e o Farol de Belém com 47 metros de altura e vista panorâmica espetacular da cidade.',
      xpReward: 200,
      iconEmoji: '🦩',
    ),
    TouristSpot(
      id: 'belem_estacao_das_docas',
      name: 'Estação das Docas',
      category: 'Cultural',
      latitude: -1.4503,
      longitude: -48.5005,
      shortHistory:
          'Antigos galpões portuários de ferro inglês do século XIX, restaurados no ano 2000 tornando-se um complexo turístico, artístico e gastronômico na Baía do Guajará.',
      funFact:
          'Os imponentes guindastes a vapor amarelos que descarregavam navios foram preservados e instalados sobre os trilhos na beira do cais.',
      xpReward: 200,
      iconEmoji: '⚓',
    ),
    TouristSpot(
      id: 'belem_museu_emilio_goeldi',
      name: 'Museu Paraense Emílio Goeldi',
      category: 'Cultural',
      latitude: -1.4525,
      longitude: -48.4760,
      shortHistory:
          'Fundado em 1866, é a mais antiga instituição de pesquisa científica sobre a Amazônia. Abriga pesquisas sobre povos indígenas, arqueologia e botânica.',
      funFact:
          'Seu parque zoobotânico histórico no centro da cidade abriga cerca de 2.000 árvores nativas e espécies raras da fauna regional.',
      xpReward: 250,
      iconEmoji: '🏛️',
    ),
    TouristSpot(
      id: 'belem_palacete_bolonha',
      name: 'Palacete Bolonha',
      category: 'Arquitetura',
      latitude: -1.4528,
      longitude: -48.4900,
      shortHistory:
          'Construído em 1905 pelo engenheiro Francisco Bolonha para sua esposa, a pianista Alice Tem-Brink. É um dos maiores tesouros do estilo Art Nouveau no Brasil.',
      funFact:
          'Foi um dos primeiros edifícios residenciais de Belém a ter elevador panorâmico e sistema inovador de ventilação natural.',
      xpReward: 200,
      iconEmoji: '🏰',
    ),
  ];

  /// Busca pontos reais da Wikipedia com base nas coordenadas GPS do usuário
  static Future<List<TouristSpot>> fetchFromWikipedia(LatLng center) async {
    try {
      final url = Uri.parse(
        'https://pt.wikipedia.org/w/api.php?action=query&list=geosearch&gscoord=${center.latitude}|${center.longitude}&gsradius=10000&gslimit=10&format=json',
      );

      final response = await http.get(url, headers: {
        'User-Agent': 'MapaDescobertaApp/1.0 (mobile exploration app)',
      }).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return [];

      final data = json.decode(response.body);
      final geosearch = data['query']?['geosearch'] as List<dynamic>?;
      if (geosearch == null || geosearch.isEmpty) return [];

      final List<TouristSpot> realSpots = [];

      for (final item in geosearch) {
        final title = item['title'] as String? ?? '';
        final pageid = item['pageid'] as int? ?? 0;
        final lat = (item['lat'] as num).toDouble();
        final lon = (item['lon'] as num).toDouble();

        // Ignora bairros e ruas genéricas, focando em monumentos, praças e prédios históricos
        if (_isGenericGeoName(title)) continue;

        // Busca o extrato histórico da Wikipedia
        final extract = await _fetchArticleExtract(pageid);
        if (extract.isEmpty) continue;

        final category = _detectCategory(title, extract);
        final emoji = _detectEmoji(category, title);

        realSpots.add(
          TouristSpot(
            id: 'wiki_$pageid',
            name: title,
            category: category,
            latitude: lat,
            longitude: lon,
            shortHistory: extract,
            funFact:
                'Ponto com registro documentado no acervo histórico enciclopédico.',
            xpReward: 200,
            iconEmoji: emoji,
          ),
        );
      }

      return realSpots;
    } catch (e) {
      debugPrint('Aviso ao consultar Wikipedia GeoSearch: $e');
      return [];
    }
  }

  static Future<String> _fetchArticleExtract(int pageid) async {
    try {
      final url = Uri.parse(
        'https://pt.wikipedia.org/w/api.php?action=query&prop=extracts&exintro=1&explaintext=1&pageids=$pageid&format=json',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'MapaDescobertaApp/1.0',
      }).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return '';
      final data = json.decode(response.body);
      final pages = data['query']?['pages'] as Map<String, dynamic>?;
      if (pages != null && pages.containsKey('$pageid')) {
        final text = pages['$pageid']?['extract'] as String? ?? '';
        // Limita a 280 caracteres para ficar conciso e agradável de ler
        if (text.length > 320) {
          final cut = text.substring(0, 320);
          final lastPeriod = cut.lastIndexOf('.');
          return lastPeriod > 100
              ? cut.substring(0, lastPeriod + 1)
              : '$cut...';
        }
        return text;
      }
    } catch (_) {}
    return '';
  }

  static bool _isGenericGeoName(String title) {
    final t = title.toLowerCase();
    return t.startsWith('bairro ') ||
        t.startsWith('subdivisão') ||
        t.startsWith('distrito ') ||
        t.startsWith('região ');
  }

  static String _detectCategory(String title, String extract) {
    final text = '${title.toLowerCase()} ${extract.toLowerCase()}';
    if (text.contains('igreja') ||
        text.contains('catedral') ||
        text.contains('basílica') ||
        text.contains('santuário') ||
        text.contains('capela')) {
      return 'Religioso / Arquitetura';
    } else if (text.contains('museu') ||
        text.contains('teatro') ||
        text.contains('palácio') ||
        text.contains('palacete') ||
        text.contains('estação') ||
        text.contains('centro cultural')) {
      return 'Cultural';
    } else if (text.contains('parque') ||
        text.contains('bosque') ||
        text.contains('jardim') ||
        text.contains('botânico') ||
        text.contains('ilha') ||
        text.contains('praia')) {
      return 'Natureza';
    } else if (text.contains('forte') ||
        text.contains('monumento') ||
        text.contains('estátua') ||
        text.contains('marco') ||
        text.contains('mercado') ||
        text.contains('praça')) {
      return 'Histórico';
    }
    return 'Patrimônio';
  }

  static String _detectEmoji(String category, String title) {
    final t = title.toLowerCase();
    if (category.contains('Religioso')) return '⛪';
    if (t.contains('teatro') || t.contains('ópera')) return '🎭';
    if (t.contains('museu')) return '🏛️';
    if (category.contains('Natureza')) return '🌳';
    if (t.contains('forte') || t.contains('castelo')) return '🏰';
    if (t.contains('mercado') || t.contains('feira')) return '🏪';
    if (t.contains('estátua') || t.contains('monumento')) return '🗿';
    return '📍';
  }

  /// Retorna os pontos reais mais próximos da localização do usuário
  static List<TouristSpot> getNearestCuratedSpots(LatLng center,
      {double maxDistanceKm = 30.0}) {
    final List<MapEntry<TouristSpot, double>> sorted = [];

    for (final spot in curatedRealSpots) {
      final distMeters = GeoUtils.distanceBetweenMeters(
        center.latitude,
        center.longitude,
        spot.latitude,
        spot.longitude,
      );
      final distKm = distMeters / 1000.0;
      if (distKm <= maxDistanceKm) {
        sorted.add(MapEntry(spot, distKm));
      }
    }

    sorted.sort((a, b) => a.value.compareTo(b.value));
    return sorted.map((e) => e.key).toList();
  }
}
