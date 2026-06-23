import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:auth_api_calling/models/post_model.dart';
import 'package:auth_api_calling/service/api_service.dart';
import 'package:auth_api_calling/service/local_storage.dart';
import 'package:auth_api_calling/service/dio_exception.dart';
import 'package:auth_api_calling/view/post_detail_page.dart';

// -------------------------
// ✨ Shimmer Skeleton Loading Widget
// -------------------------
class ShimmerLoading extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerLoading({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              colors: const [
                Color(0xFF27273F),
                Color(0xFF3F3D56),
                Color(0xFF27273F),
              ],
              stops: const [0.0, 0.5, 1.0],
              begin: Alignment(-1.0 + (_controller.value * 2), -0.3),
              end: Alignment(1.0 + (_controller.value * 2), 0.3),
            ),
          ),
        );
      },
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ApiService _apiService = ApiService();
  late final ScrollController _scrollController;
  
  // Post list state
  List<Post> _posts = [];
  bool _isLoading = false;
  bool _isCachedData = false;
  String _consoleLog = 'Initialize a request by tapping any action...';

  // Pagination state
  int _currentPage = 1;
  final int _limit = 10;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_scrollListener);
    _loadInitialPosts();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 100) {
      _loadMorePosts();
    }
  }

  // Load cached posts first, if not found fetch page 1 from API
  Future<void> _loadInitialPosts() async {
    setState(() {
      _isLoading = true;
    });

    final cachedStr = LocalStorage.getString('cached_posts');
    if (cachedStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(cachedStr);
        setState(() {
          _posts = decoded.map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
          _isCachedData = true;
          _isLoading = false;
          _currentPage = 1;
          _hasMore = true;
          _consoleLog = 'Loaded ${_posts.length} posts from local storage cache.';
        });
        return;
      } catch (e) {
        await LocalStorage.remove('cached_posts');
      }
    }

    await _fetchPostsFromServer(page: 1, isRefresh: true);
  }

  // Fetch posts from Server
  Future<void> _fetchPostsFromServer({required int page, bool isRefresh = false}) async {
    if (isRefresh) {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _hasMore = true;
      });
    } else {
      setState(() {
        _isLoadingMore = true;
      });
    }

    try {
      final fetchedPosts = await _apiService.getPosts(page: page, limit: _limit);
      
      setState(() {
        if (isRefresh) {
          _posts = fetchedPosts;
          _isCachedData = false;
          _isLoading = false;
          final jsonStr = jsonEncode(fetchedPosts.map((e) => e.toJson()).toList());
          LocalStorage.saveString('cached_posts', jsonStr);
        } else {
          _posts.addAll(fetchedPosts);
          _isLoadingMore = false;
        }

        _currentPage = page;
        if (fetchedPosts.length < _limit) {
          _hasMore = false;
        }

        _consoleLog = 'GET /posts?_page=$page&_limit=$_limit successful.\n'
            'Fetched ${fetchedPosts.length} posts. Total loaded: ${_posts.length}';
      });

      _showSnackbar(
        isRefresh ? 'Posts refreshed successfully!' : 'Page $page loaded!',
        Colors.green,
      );
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _consoleLog = 'Error fetching posts (Page: $page) [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _consoleLog = 'Error fetching posts (Page: $page): $e';
      });
      _showSnackbar('Failed to fetch posts', Colors.red);
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoadingMore || !_hasMore) return;
    await _fetchPostsFromServer(page: _currentPage + 1);
  }

  // Tap handler pushing details to the new screen
  Future<void> _fetchSinglePost(int id) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailPage(postId: id),
      ),
    );

    if (result == 'deleted') {
      setState(() {
        _posts.removeWhere((p) => p.id == id);
      });
      _consoleLog = 'Post ID $id was deleted from details screen.';
    } else if (result == 'updated') {
      // Fetch fresh list to align edits
      _fetchPostsFromServer(page: 1, isRefresh: true);
    }
  }

  // POST /posts
  Future<void> _createPost(String title, String body) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final newPost = Post(title: title, body: body, userId: 1);
      final createdPost = await _apiService.createPost(newPost);
      setState(() {
        _posts.insert(0, createdPost);
        _isLoading = false;
        _consoleLog = 'POST /posts successful.\n\nCreated Post:\n${jsonEncode(createdPost.toJson())}';
      });
      _showSnackbar('Post created successfully! (ID: ${createdPost.id})', Colors.green);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error creating post [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error creating post: $e';
      });
      _showSnackbar('Failed to create post', Colors.red);
    }
  }

  // PUT /posts/{id}
  Future<void> _updatePostPut(int id, String title, String body) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final updatedPost = Post(id: id, userId: 1, title: title, body: body);
      final responsePost = await _apiService.updatePostPut(id, updatedPost);

      setState(() {
        final index = _posts.indexWhere((p) => p.id == id);
        if (index != -1) {
          _posts[index] = responsePost;
        }
        _isLoading = false;
        _consoleLog = 'PUT /posts/$id successful.\n\nResponse:\n${jsonEncode(responsePost.toJson())}';
      });
      _showSnackbar('Post updated (PUT) successfully!', Colors.green);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PUT /posts/$id [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PUT /posts/$id: $e';
      });
      _showSnackbar('Failed to update post via PUT', Colors.red);
    }
  }

  // PATCH /posts/{id}
  Future<void> _updatePostPatch(int id, Map<String, dynamic> patchFields) async {
    setState(() {
      _isLoading = true;
    });
    try {
      final responsePost = await _apiService.updatePostPatch(id, patchFields);
      setState(() {
        final index = _posts.indexWhere((p) => p.id == id);
        if (index != -1) {
          _posts[index] = responsePost;
        }
        _isLoading = false;
        _consoleLog = 'PATCH /posts/$id successful.\n\nResponse:\n${jsonEncode(responsePost.toJson())}';
      });
      _showSnackbar('Post updated (PATCH) successfully!', Colors.green);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PATCH /posts/$id [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in PATCH /posts/$id: $e';
      });
      _showSnackbar('Failed to update post via PATCH', Colors.red);
    }
  }

  // DELETE /posts/{id}
  Future<void> _deletePost(int id) async {
    setState(() {
      _isLoading = true;
    });
    try {
      await _apiService.deletePost(id);
      setState(() {
        _posts.removeWhere((p) => p.id == id);
        _isLoading = false;
        _consoleLog = 'DELETE /posts/$id successful. Post removed from UI list.';
      });
      _showSnackbar('Post deleted successfully!', Colors.green);
    } on DioExceptions catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in DELETE /posts/$id [API Error]: ${e.message}';
      });
      _showSnackbar(e.message, Colors.red);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _consoleLog = 'Error in DELETE /posts/$id: $e';
      });
      _showSnackbar('Failed to delete post', Colors.red);
    }
  }

  // Clear local cache storage
  Future<void> _clearLocalCache() async {
    await LocalStorage.clear();
    setState(() {
      _isCachedData = false;
      _posts = [];
      _currentPage = 1;
      _hasMore = true;
      _consoleLog = 'Local Storage cleared successfully.';
    });
    _showSnackbar('Cache Cleared!', Colors.orange);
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

  void _showCreatePostDialog() {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Create New Post (POST /posts)'),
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
                if (title.isNotEmpty && body.isNotEmpty) {
                  Navigator.pop(context);
                  _createPost(title, body);
                }
              },
              child: const Text('Submit POST'),
            ),
          ],
        );
      },
    );
  }

  void _showEditPostDialog(Post post, bool isPut) {
    final titleController = TextEditingController(text: post.title);
    final bodyController = TextEditingController(text: post.body);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isPut ? 'Full Update (PUT /posts/${post.id})' : 'Partial Update (PATCH /posts/${post.id})'),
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
                  _updatePostPut(post.id ?? 1, title, body);
                } else {
                  final Map<String, dynamic> patches = {};
                  if (title != post.title) patches['title'] = title;
                  if (body != post.body) patches['body'] = body;
                  _updatePostPatch(post.id ?? 1, patches);
                }
              },
              child: Text(isPut ? 'Submit PUT' : 'Submit PATCH'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPostsSkeletonList() {
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: Color(0xFF27273F),
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerLoading(width: 32, height: 32, borderRadius: 16),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLoading(width: 160, height: 16),
                    SizedBox(height: 8),
                    ShimmerLoading(width: double.infinity, height: 12),
                    SizedBox(height: 4),
                    ShimmerLoading(width: 200, height: 12),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.dashboard_customize, color: Colors.white),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF3F3D56)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: const Text(
          'API & Storage Center',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        actions: [
          Row(
            children: [
              Icon(
                _isCachedData ? Icons.sd_storage : Icons.cloud_done,
                color: _isCachedData ? Colors.orange : Colors.greenAccent,
                size: 18,
              ),
              if (width > 480) ...[
                const SizedBox(width: 6),
                Text(
                  _isCachedData ? 'Cached Data' : 'Live Data',
                  style: TextStyle(
                    color: _isCachedData ? Colors.orange : Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(width: 16),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Posts List (Occupies full screen height except console)
          Expanded(
            flex: 7,
            child: Container(
              color: const Color(0xFF1E1E2C),
              child: Column(
                children: [
                  // Operations toolbar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    color: const Color(0xFF181824),
                    child: Row(
                      children: [
                        const Text(
                          'POSTS LIST',
                          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.blueAccent),
                          tooltip: 'Force refresh list (Page 1)',
                          onPressed: () => _fetchPostsFromServer(page: 1, isRefresh: true),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
                          tooltip: 'Clear storage cache',
                          onPressed: _clearLocalCache,
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: _showCreatePostDialog,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Post'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6C63FF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Posts list loading/rendering
                  Expanded(
                    child: _isLoading
                        ? _buildPostsSkeletonList()
                        : _posts.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.folder_open, size: 48, color: Colors.grey),
                                    const SizedBox(height: 8),
                                    const Text('No posts loaded.', style: TextStyle(color: Colors.grey)),
                                    const SizedBox(height: 12),
                                    ElevatedButton(
                                      onPressed: () => _fetchPostsFromServer(page: 1, isRefresh: true),
                                      child: const Text('Fetch from API'),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(12),
                                itemCount: _posts.length + (_hasMore ? 1 : 0),
                                separatorBuilder: (context, index) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  if (index == _posts.length) {
                                    return _isLoadingMore
                                        ? const Padding(
                                            padding: EdgeInsets.symmetric(vertical: 12),
                                            child: Center(child: CircularProgressIndicator()),
                                          )
                                        : InkWell(
                                            onTap: _loadMorePosts,
                                            child: Container(
                                              padding: const EdgeInsets.all(14),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF181824),
                                                borderRadius: BorderRadius.circular(10),
                                                border: Border.all(color: const Color(0x336C63FF)),
                                              ),
                                              child: const Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Icon(Icons.arrow_downward, size: 18, color: Color(0xFF908CFF)),
                                                  SizedBox(width: 8),
                                                  Text(
                                                    'Load More Posts',
                                                    style: TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF908CFF),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                  }

                                  final post = _posts[index];
                                  return InkWell(
                                    onTap: () => _fetchSinglePost(post.id ?? 1),
                                    borderRadius: BorderRadius.circular(10),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF27273F),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundColor: const Color(0xFF3F3D56),
                                            child: Text(
                                              '${post.id ?? ""}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  post.title,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  post.body,
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.grey,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          PopupMenuButton<String>(
                                            icon: const Icon(Icons.more_vert, color: Colors.grey),
                                            onSelected: (action) {
                                              if (action == 'edit_put') {
                                                _showEditPostDialog(post, true);
                                              } else if (action == 'edit_patch') {
                                                _showEditPostDialog(post, false);
                                              } else if (action == 'delete') {
                                                _deletePost(post.id ?? 1);
                                              }
                                            },
                                            itemBuilder: (BuildContext context) => [
                                              const PopupMenuItem<String>(
                                                value: 'edit_put',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.edit, size: 16, color: Colors.blueAccent),
                                                    SizedBox(width: 8),
                                                    Text('PUT Edit'),
                                                  ],
                                                ),
                                              ),
                                              const PopupMenuItem<String>(
                                                value: 'edit_patch',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.offline_bolt, size: 16, color: Colors.amberAccent),
                                                    SizedBox(width: 8),
                                                    Text('PATCH Edit'),
                                                  ],
                                                ),
                                              ),
                                              const PopupMenuItem<String>(
                                                value: 'delete',
                                                child: Row(
                                                  children: [
                                                    Icon(Icons.delete, size: 16, color: Colors.redAccent),
                                                    SizedBox(width: 8),
                                                    Text('DELETE'),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          ),

          // Log Panel Console (Kept on dashboard for actions logged here)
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
                        'DASHBOARD ACTION CONSOLE',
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
    );
  }
}
