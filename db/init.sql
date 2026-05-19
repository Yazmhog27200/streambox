-- StreamBox Database Schema

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE IF NOT EXISTS users (
    id         SERIAL PRIMARY KEY,
    name       VARCHAR(100) NOT NULL,
    email      VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role       VARCHAR(20) DEFAULT 'user' CHECK (role IN ('user', 'admin')),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS movies (
    id           SERIAL PRIMARY KEY,
    title        VARCHAR(255) NOT NULL,
    description  TEXT,
    genre        VARCHAR(100),
    release_year INTEGER,
    director     VARCHAR(150),
    duration_min INTEGER,
    rating       DECIMAL(3,1) DEFAULT 0,
    poster_url   TEXT,
    backdrop_url TEXT,
    created_at   TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ratings (
    id         SERIAL PRIMARY KEY,
    user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    movie_id   INTEGER NOT NULL REFERENCES movies(id) ON DELETE CASCADE,
    score      INTEGER NOT NULL CHECK (score BETWEEN 1 AND 10),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (user_id, movie_id)
);

CREATE INDEX IF NOT EXISTS idx_movies_genre ON movies(genre);
CREATE INDEX IF NOT EXISTS idx_movies_rating ON movies(rating DESC);
CREATE INDEX IF NOT EXISTS idx_ratings_movie ON ratings(movie_id);

-- Seed: admin user (password: Admin1234!)
INSERT INTO users (name, email, password_hash, role) VALUES
('Admin', 'admin@streambox.local', '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4J/6RdMfZW', 'admin')
ON CONFLICT DO NOTHING;

-- Seed: demo user (password: Demo1234!)
INSERT INTO users (name, email, password_hash, role) VALUES
('Demo User', 'demo@streambox.local', '$2a$12$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'user')
ON CONFLICT DO NOTHING;

-- Seed: movies
INSERT INTO movies (title, description, genre, release_year, director, duration_min, rating, poster_url) VALUES
('Inception', 'A thief who steals corporate secrets through dream-sharing technology is given the inverse task of planting an idea into the mind of a C.E.O.', 'Sci-Fi', 2010, 'Christopher Nolan', 148, 8.8, 'https://picsum.photos/seed/inception/300/450'),
('The Dark Knight', 'When the menace known as the Joker wreaks havoc and chaos on the people of Gotham, Batman must accept one of the greatest psychological and physical tests.', 'Action', 2008, 'Christopher Nolan', 152, 9.0, 'https://picsum.photos/seed/darkknight/300/450'),
('Interstellar', 'A team of explorers travel through a wormhole in space in an attempt to ensure humanity''s survival.', 'Sci-Fi', 2014, 'Christopher Nolan', 169, 8.6, 'https://picsum.photos/seed/interstellar/300/450'),
('The Matrix', 'A computer hacker learns from mysterious rebels about the true nature of his reality and his role in the war against its controllers.', 'Sci-Fi', 1999, 'Lana Wachowski', 136, 8.7, 'https://picsum.photos/seed/matrix/300/450'),
('Parasite', 'Greed and class discrimination threaten the newly formed symbiotic relationship between the wealthy Park family and the destitute Kim clan.', 'Drama', 2019, 'Bong Joon-ho', 132, 8.5, 'https://picsum.photos/seed/parasite/300/450'),
('The Shawshank Redemption', 'Two imprisoned men bond over a number of years, finding solace and eventual redemption through acts of common decency.', 'Drama', 1994, 'Frank Darabont', 142, 9.3, 'https://picsum.photos/seed/shawshank/300/450'),
('Pulp Fiction', 'The lives of two mob hitmen, a boxer, a gangster and his wife, and a pair of diner bandits intertwine in four tales of violence and redemption.', 'Crime', 1994, 'Quentin Tarantino', 154, 8.9, 'https://picsum.photos/seed/pulpfiction/300/450'),
('The Godfather', 'An organized crime dynasty''s aging patriarch transfers control of his clandestine empire to his reluctant son.', 'Crime', 1972, 'Francis Ford Coppola', 175, 9.2, 'https://picsum.photos/seed/godfather/300/450'),
('Spirited Away', 'During her family''s move to the suburbs, a sullen 10-year-old girl wanders into a world ruled by gods, witches, and spirits.', 'Animation', 2001, 'Hayao Miyazaki', 125, 8.6, 'https://picsum.photos/seed/spirited/300/450'),
('Dune', 'A noble family becomes embroiled in a war for control over the galaxy''s most valuable asset while its heir becomes troubled by visions of a dark future.', 'Sci-Fi', 2021, 'Denis Villeneuve', 155, 8.0, 'https://picsum.photos/seed/dune/300/450'),
('Oppenheimer', 'The story of American scientist J. Robert Oppenheimer and his role in the development of the atomic bomb during World War II.', 'Biography', 2023, 'Christopher Nolan', 180, 8.9, 'https://picsum.photos/seed/oppenheimer/300/450'),
('Everything Everywhere All at Once', 'A middle-aged Chinese immigrant is swept up into an insane adventure in which she alone can save existence by exploring other universes.', 'Sci-Fi', 2022, 'Daniel Kwan', 139, 8.1, 'https://picsum.photos/seed/eeaao/300/450')
ON CONFLICT DO NOTHING;
