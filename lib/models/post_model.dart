class Post {
  final int? id;
  final int? userId;
  final String title;
  final String body;

  Post({this.id, this.userId, required this.title, required this.body});

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'],
      userId: json['userId'],
      title: json['title'] ?? '',
      body: json['body'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'title': title,
      'body': body,
    };
    if (id != null) data['id'] = id;
    if (userId != null) data['userId'] = userId;
    return data;
  }
}
