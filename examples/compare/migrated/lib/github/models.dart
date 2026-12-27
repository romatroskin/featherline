/// What GitHub sends, and its shape. Logic only.
library;

import 'package:featherline/core.dart';

class Repo {
  const Repo({
    required this.id,
    required this.owner,
    required this.name,
    required this.description,
    required this.stars,
  });

  final int id;
  final String owner;
  final String name;
  final String? description;
  final int stars;

  String get path => '$owner/$name';
}

/// A repository in GitHub's own format, both ways.
final repoShape = shape<Repo>(
  (int id, String owner, String name, String? description, int stars) =>
      Repo(id: id, owner: owner, name: name, description: description, stars: stars),
  {
    'id': (r) => r.id,
    'owner.login': (r) => r.owner,
    'name': (r) => r.name,
    'description': (r) => r.description,
    'stargazers_count': (r) => r.stars,
  },
);
