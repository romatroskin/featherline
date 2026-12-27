import 'package:featherline/core.dart';

class Repo {
  const Repo(this.id, this.owner, this.name, this.description, this.stars);

  final int id;
  final String owner;
  final String name;
  final String? description;
  final int stars;

  String get path => '$owner/$name';
}

/// A repository in GitHub's own format.
final repoShape = shape<Repo>(Repo.new, {
  'id': (r) => r.id,
  'owner.login': (r) => r.owner,
  'name': (r) => r.name,
  'description': (r) => r.description,
  'stargazers_count': (r) => r.stars,
});
