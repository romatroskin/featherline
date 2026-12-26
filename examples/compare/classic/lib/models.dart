class Repo {
  const Repo({
    required this.id,
    required this.owner,
    required this.name,
    required this.description,
    required this.stars,
  });

  factory Repo.fromJson(Map<String, dynamic> json) => Repo(
    id: json['id'] as int,
    owner: (json['owner'] as Map<String, dynamic>)['login'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    stars: json['stargazers_count'] as int,
  );

  final int id;
  final String owner;
  final String name;
  final String? description;
  final int stars;

  String get path => '$owner/$name';

  Map<String, dynamic> toJson() => {
    'id': id,
    'owner': {'login': owner},
    'name': name,
    'description': description,
    'stargazers_count': stars,
  };
}
