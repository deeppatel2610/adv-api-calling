import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:auth_api_calling/models/post_model.dart';
import 'package:auth_api_calling/models/comment_model.dart';
import 'package:auth_api_calling/service/api_service.dart';
import 'package:auth_api_calling/service/dio_exception.dart';
import 'package:auth_api_calling/view/dashboard_page.dart'; // import to reuse ShimmerLoading

class PostDetailPage extends StatefulWidget {
  final int postId;

  const PostDetailPage({super.key, required this.postId});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final ApiService _apiService = ApiService();
  Post? _post;
  bool _isLoading = true;
  String _consoleLog = 'Loading post details...';

  // Comments state
  List<Comment> _commentsNested = [];
  List<Comment> _commentsQuery = [];
  bool _isLoadingComments = true;

  @override
  void initState() {
    super.initState();
    _fetchPostDetails();
  }

  Future<void> _fetchPostDetails() async {
    setState(() {
      _isLoading = true;
      _isLoadingComments = true;
    });

    try {
      final post = await _apiService.getPost(widget.postId);
      setState(() {
        _post = post;
        _isLoading = false;
        _consoleLog = 'GET /posts/${widget.postId} successful.\n\nResponse:\n${jsonEncode(post.toJson())}';
      });

      // Fetch comments after loading post details
      _fetchComments(widget.postId);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingComments = false;
        _consoleLog = 'Error fetching post ${widget.postId} [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingComments = false;
        _consoleLog = 'Error fetching post ${widget.postId}: $e';
      });
      _showSnackbar('Failed to load post details', Colors.red);
    }
  }

  Future<void> _fetchComments(int postId) async {
    try {
      final commentsNested = await _apiService.getPostCommentsNested(postId);
      final commentsQuery = await _apiService.getCommentsByPostId(postId);

      setState(() {
        _commentsNested = commentsNested;
        _commentsQuery = commentsQuery;
        _isLoadingComments = false;
        _consoleLog += '\n\nGET /posts/$postId/comments count: ${commentsNested.length}\n'
            'GET /comments?postId=$postId count: ${commentsQuery.length}';
      });
    } on DioExceptions catch (e) {
      setState(() {
        _isLoadingComments = false;
        _consoleLog += '\n\nError fetching comments [API Error]: ${e.message}';
      });
    } catch (e) {
      setState(() {
        _isLoadingComments = false;
        _consoleLog += '\n\nError fetching comments: $e';
      });
    }
  }

  // PUT /posts/{id}
  Future<void> _updatePostPut(String title, String body) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final updatedPost = Post(id: widget.postId, userId: 1, title: title, body: body);
      final responsePost = await _apiService.updatePostPut(widget.postId, updatedPost);

      setState(() {
        _post = responsePost;
        _isLoading = false;
        _consoleLog = 'PUT /posts/${widget.postId} successful.\n\nResponse:\n${jsonEncode(responsePost.toJson())}';
      });
      _showSnackbar('Post updated (PUT) successfully!', Colors.green);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PUT /posts/${widget.postId} [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PUT /posts/${widget.postId}: $e';
      });
      _showSnackbar('Failed to update post via PUT', Colors.red);
    }
  }

  // PATCH /posts/{id}
  Future<void> _updatePostPatch(Map<String, dynamic> patchFields) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final responsePost = await _apiService.updatePostPatch(widget.postId, patchFields);
      setState(() {
        _post = responsePost;
        _isLoading = false;
        _consoleLog = 'PATCH /posts/${widget.postId} successful.\n\nResponse:\n${jsonEncode(responsePost.toJson())}';
      });
      _showSnackbar('Post updated (PATCH) successfully!', Colors.green);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PATCH /posts/${widget.postId} [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PATCH /posts/${widget.postId}: $e';
      });
      _showSnackbar('Failed to update post via PATCH', Colors.red);
    }
  }

  // DELETE /posts/{id}
  Future<void> _deletePost() async {
    setState(() {
      _isLoading = true;
    });
    try {
      await _apiService.deletePost(widget.postId);
      _showSnackbar('Post deleted successfully!', Colors.green);
      if (!mounted) return;
      // Navigate back and tell dashboard it was deleted
      Navigator.pop(context, 'deleted');
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in DELETE /posts/${widget.postId} [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in DELETE /posts/${widget.postId}: $e';
      });
      _showSnackbar('Failed to delete post', Colors.red);
    }
  }

  void _showSnackbar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showEditPostDialog(bool isPut) {
    if (_post == null) return;
    final titleController = TextEditingController(text: _post!.title);
    final bodyController = TextEditingController(text: _post!.body);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isPut ? 'Full Update (PUT /posts/${widget.postId})' : 'Partial Update (PATCH /posts/${widget.postId})'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bodyController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Body Content',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final title = titleController.text.trim();
                final body = bodyController.text.trim();
                Navigator.pop(context);
                if (isPut) {
                  _updatePostPut(title, body);
                } else {
                  final Map<String, dynamic> patches = {};
                  if (title != _post!.title) patches['title'] = title;
                  if (body != _post!.body) patches['body'] = body;
                  _updatePostPatch(patches);
                }
              },
              child: Text(isPut ? 'Submit PUT' : 'Submit PATCH'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailsSkeleton() {
    return const SingleChildScrollView(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerLoading(width: 120, height: 20),
          SizedBox(height: 16),
          ShimmerLoading(width: 280, height: 28),
          SizedBox(height: 12),
          ShimmerLoading(width: double.infinity, height: 16),
          SizedBox(height: 6),
          ShimmerLoading(width: double.infinity, height: 16),
          SizedBox(height: 6),
          ShimmerLoading(width: 180, height: 16),
          SizedBox(height: 32),
          ShimmerLoading(width: 200, height: 20),
          SizedBox(height: 12),
          ShimmerLoading(width: double.infinity, height: 40),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF3F3D56)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text(
          _post == null ? 'Post Details' : 'Post Details: ${widget.postId}',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            // Return 'updated' back to list so it refreshes just in case
            Navigator.pop(context, 'updated');
          },
        ),
      ),
      body: Container(
        color: const Color(0xFF161622),
        child: Column(
          children: [
            Expanded(
              flex: 6,
              child: _isLoading || _post == null
                  ? _buildDetailsSkeleton()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Badge(
                                label: Text('GET /posts/{id}'),
                                backgroundColor: Colors.indigo,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Post ID: ${_post!.id}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _post!.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _post!.body,
                            style: const TextStyle(
                              fontSize: 15,
                              color: Color(0xFFD4D4E8),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Actions Panel
                          const Text(
                            'ENDPOINT SIMULATOR ACTIONS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.edit, size: 14, color: Colors.blueAccent),
                                label: const Text('PUT /posts/{id} (Full Edit)'),
                                onPressed: () => _showEditPostDialog(true),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.offline_bolt, size: 14, color: Colors.amberAccent),
                                label: const Text('PATCH /posts/{id} (Partial)'),
                                onPressed: () => _showEditPostDialog(false),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.delete, size: 14, color: Colors.redAccent),
                                label: const Text('DELETE /posts/{id}'),
                                onPressed: _deletePost,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Comments Section
                          const Row(
                            children: [
                              Icon(Icons.comment, size: 18, color: Colors.greenAccent),
                              SizedBox(width: 8),
                              Text(
                                'COMMENTS LOAD TEST COMPARISON',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          _isLoadingComments
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: Center(child: CircularProgressIndicator()),
                                )
                              : LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (constraints.maxWidth < 450) {
                                      return Column(
                                        children: [
                                          _buildCommentColumn(
                                            'Nested Endpoint\nGET /posts/${widget.postId}/comments',
                                            _commentsNested,
                                          ),
                                          const SizedBox(height: 12),
                                          _buildCommentColumn(
                                            'Query Parameter Route\nGET /comments?postId=${widget.postId}',
                                            _commentsQuery,
                                          ),
                                        ],
                                      );
                                    }
                                    return Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildCommentColumn(
                                            'Nested Endpoint\nGET /posts/${widget.postId}/comments',
                                            _commentsNested,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _buildCommentColumn(
                                            'Query Parameter Route\nGET /comments?postId=${widget.postId}',
                                            _commentsQuery,
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                        ],
                      ),
                    ),
            ),

            // Log Panel Console
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F0F16),
                  border: Border(
                    top: BorderSide(color: Color(0xFF27273F), width: 1.5),
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.terminal, size: 16, color: Colors.greenAccent),
                        SizedBox(width: 8),
                        Text(
                          'API CLIENT LOGGER CONSOLE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.greenAccent,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(
                          _consoleLog,
                          style: const TextStyle(
                            fontFamily: 'Courier',
                            fontSize: 12,
                            color: Color(0xFFDDDDDD),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentColumn(String title, List<Comment> comments) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2C),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF27273F)),
          ),
          child: comments.isEmpty
              ? const Center(
                  child: Text('No comments', style: TextStyle(fontSize: 11, color: Colors.grey)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(6),
                  itemCount: comments.length,
                  itemBuilder: (context, idx) {
                    final c = comments[idx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF27273F),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF908CFF),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
