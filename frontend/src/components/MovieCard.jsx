import { Link } from 'react-router-dom';

export default function MovieCard({ movie }) {
  return (
    <Link to={`/movies/${movie.id}`} className="movie-card">
      <img src={movie.poster_url} alt={movie.title} loading="lazy" />
      <div className="movie-card-info">
        <div className="movie-card-title" title={movie.title}>{movie.title}</div>
        <div className="movie-card-meta">
          <span>{movie.release_year}</span>
          <span className="movie-card-rating">★ {parseFloat(movie.rating).toFixed(1)}</span>
        </div>
      </div>
    </Link>
  );
}
