import 'package:flutter/material.dart';
import 'enums.dart';

/// Filières agricoles. Elles déterminent l'interface dédiée du back office
/// vendeur : selon ce que le producteur vend, on adapte l'unité par défaut et
/// les suggestions de produits.
enum AgriDomain { maraichage, fruits, cereales, elevage, autre }

class AgriDomainInfo {
  final AgriDomain domain;
  final String label;
  final IconData icon;
  final ProductUnit defaultUnit;
  final List<String> suggestions;

  const AgriDomainInfo({
    required this.domain,
    required this.label,
    required this.icon,
    required this.defaultUnit,
    required this.suggestions,
  });
}

const Map<AgriDomain, AgriDomainInfo> kDomains = {
  AgriDomain.maraichage: AgriDomainInfo(
    domain: AgriDomain.maraichage,
    label: 'Maraîchage',
    icon: Icons.local_florist,
    defaultUnit: ProductUnit.kg,
    suggestions: ['Tomate', 'Piment', 'Oignon', 'Carotte', 'Gombo', 'Salade'],
  ),
  AgriDomain.fruits: AgriDomainInfo(
    domain: AgriDomain.fruits,
    label: 'Fruits',
    icon: Icons.spa,
    defaultUnit: ProductUnit.unite,
    suggestions: ['Ananas', 'Mangue', 'Banane', 'Papaye', 'Orange'],
  ),
  AgriDomain.cereales: AgriDomainInfo(
    domain: AgriDomain.cereales,
    label: 'Céréales & tubercules',
    icon: Icons.grass,
    defaultUnit: ProductUnit.sac,
    suggestions: ['Maïs', 'Riz', 'Manioc', 'Igname', 'Soja', 'Haricot'],
  ),
  AgriDomain.elevage: AgriDomainInfo(
    domain: AgriDomain.elevage,
    label: 'Élevage & produits animaux',
    icon: Icons.egg_alt,
    defaultUnit: ProductUnit.unite,
    suggestions: ['Poulet', 'Œufs', 'Poisson', 'Miel'],
  ),
  AgriDomain.autre: AgriDomainInfo(
    domain: AgriDomain.autre,
    label: 'Autre',
    icon: Icons.agriculture,
    defaultUnit: ProductUnit.unite,
    suggestions: [],
  ),
};

/// Utilitaires de classification cultures → filières.
class AgriDomains {
  AgriDomains._();

  static AgriDomainInfo info(AgriDomain domain) => kDomains[domain]!;

  /// Devine la filière d'une culture d'après les listes de suggestions.
  static AgriDomain classify(String culture) {
    final c = culture.trim().toLowerCase();
    for (final entry in kDomains.entries) {
      if (entry.value.suggestions.any((s) => s.toLowerCase() == c)) {
        return entry.key;
      }
    }
    return AgriDomain.autre;
  }

  /// Filières d'un producteur d'après ce qu'il produit/vend.
  static List<AgriDomain> fromCultures(List<String> cultures) {
    final set = <AgriDomain>{};
    for (final c in cultures) {
      set.add(classify(c));
    }
    set.remove(AgriDomain.autre);
    if (set.isEmpty) return [AgriDomain.autre];
    return set.toList();
  }
}
