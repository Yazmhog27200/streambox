const express = require('express');
const NodeCache = require('node-cache');
const { pool } = require('../db');
const { authenticate } = require('../middleware/auth');

const router = express.Router();
const cache = new NodeCache({ stdTTL: 60 });

router.get('/', authenticate, async (req, res) => {
  const page = Math.max(1, parseInt(req.query.page) || 1);
  const limit = Math.min(50, Math.max(1, parseInt(req.query.limit) || 10));
  const offset = (page - 1) * limit;
  const genre = req.query.genre || null;

  const cacheKey = `movies:${page}:${limit}:${genre}`;
  const cached = cache.get(cacheKey);
  if (cached) return res.json(cached);

  try {
    const params = [limit, offset];
    let whereClause = '';
    if (genre) {
      params.push(genre);
      whereClause = `WHERE genre = $${params.length}`;
    }

    const [moviesResult, countResult] = await Promise.all([
      pool.query(
        `SELECT id, title, genre, release_year, rating, poster_url, description
         FROM movies ${whereClause} ORDER BY rating DESC LIMIT $1 OFFSET $2`,
        params
      ),
      pool.query(`SELECT COUNT(*) FROM movies ${whereClause}`, genre ? [genre] : []),
    ]);

    const total = parseInt(countResult.rows[0].count);
    const response = {
      movies: moviesResult.rows,
      pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    };
    cache.set(cacheKey, response);
    res.json(response);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.get('/:id', authenticate, async (req, res) => {
  const id = parseInt(req.params.id);
  if (isNaN(id)) return res.status(400).json({ error: 'Invalid movie ID' });

  const cacheKey = `movie:${id}`;
  const cached = cache.get(cacheKey);
  if (cached) return res.json(cached);

  try {
    const { rows } = await pool.query(
      `SELECT m.*, COALESCE(AVG(r.score), 0) AS avg_rating, COUNT(r.id) AS rating_count
       FROM movies m LEFT JOIN ratings r ON r.movie_id = m.id
       WHERE m.id = $1 GROUP BY m.id`,
      [id]
    );
    if (!rows.length) return res.status(404).json({ error: 'Movie not found' });
    cache.set(cacheKey, rows[0]);
    res.json(rows[0]);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

router.post('/:id/ratings', authenticate, async (req, res) => {
  const movieId = parseInt(req.params.id);
  const { score } = req.body;
  if (isNaN(movieId)) return res.status(400).json({ error: 'Invalid movie ID' });
  if (!score || score < 1 || score > 10) {
    return res.status(400).json({ error: 'Score must be between 1 and 10' });
  }
  try {
    await pool.query(
      `INSERT INTO ratings (user_id, movie_id, score)
       VALUES ($1, $2, $3)
       ON CONFLICT (user_id, movie_id) DO UPDATE SET score = $3, updated_at = NOW()`,
      [req.user.id, movieId, score]
    );
    cache.del(`movie:${movieId}`);
    res.json({ message: 'Rating saved' });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Internal server error' });
  }
});

module.exports = router;
