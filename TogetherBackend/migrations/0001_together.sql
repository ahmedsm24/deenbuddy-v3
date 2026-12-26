-- TogetherBackend/migrations/0001_together.sql
CREATE TABLE accounts (
    id TEXT PRIMARY KEY NOT NULL,
    apple_subject_digest TEXT NOT NULL UNIQUE
);

CREATE TABLE auth_challenges (
    nonce_digest TEXT PRIMARY KEY NOT NULL,
    expires_at INTEGER NOT NULL
);
CREATE INDEX auth_challenge_expiry ON auth_challenges(expires_at);

CREATE TABLE sessions (
    token_digest TEXT PRIMARY KEY NOT NULL,
    account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    expires_at INTEGER NOT NULL
);
CREATE INDEX session_expiry ON sessions(expires_at);

CREATE TABLE rate_limits (
    scope TEXT NOT NULL,
    bucket INTEGER NOT NULL,
    hits INTEGER NOT NULL,
    PRIMARY KEY (scope, bucket)
) WITHOUT ROWID;
CREATE INDEX rate_bucket ON rate_limits(bucket);

CREATE TABLE pairs (
    id TEXT PRIMARY KEY NOT NULL,
    owner_id TEXT NOT NULL REFERENCES accounts(id),
    peer_id TEXT REFERENCES accounts(id),
    state TEXT NOT NULL CHECK (state IN ('invited', 'verifying', 'active', 'revoked')),
    invite_digest TEXT UNIQUE,
    owner_key TEXT,
    peer_key TEXT,
    owner_verified INTEGER NOT NULL DEFAULT 0 CHECK (owner_verified IN (0, 1)),
    peer_verified INTEGER NOT NULL DEFAULT 0 CHECK (peer_verified IN (0, 1)),
    owner_consent INTEGER NOT NULL DEFAULT 0 CHECK (owner_consent BETWEEN 0 AND 7),
    peer_consent INTEGER NOT NULL DEFAULT 0 CHECK (peer_consent BETWEEN 0 AND 7),
    revision INTEGER NOT NULL DEFAULT 1 CHECK (revision > 0),
    expires_at INTEGER NOT NULL,
    revoked_at INTEGER,
    CHECK (owner_id <> peer_id),
    CHECK (
        (state = 'invited' AND peer_id IS NULL AND invite_digest IS NOT NULL AND owner_key IS NOT NULL
          AND peer_key IS NULL AND owner_verified = 0 AND peer_verified = 0) OR
        (state = 'verifying' AND peer_id IS NOT NULL AND invite_digest IS NULL AND owner_key IS NOT NULL
          AND peer_key IS NOT NULL AND (owner_verified + peer_verified) < 2) OR
        (state = 'active' AND peer_id IS NOT NULL AND invite_digest IS NULL AND owner_key IS NOT NULL
          AND peer_key IS NOT NULL AND owner_verified = 1 AND peer_verified = 1) OR
        (state = 'revoked' AND invite_digest IS NULL AND owner_key IS NULL AND peer_key IS NULL)
    ),
    CHECK ((state = 'revoked') = (revoked_at IS NOT NULL)),
    CHECK (state = 'active' OR (owner_consent = 0 AND peer_consent = 0))
);
CREATE INDEX pair_expiry ON pairs(state, expires_at);

CREATE INDEX pair_revocation ON pairs(state, revoked_at);

-- One pending or active pairing per account, regardless of which side invited.
CREATE TABLE pair_memberships (
    account_id TEXT PRIMARY KEY NOT NULL REFERENCES accounts(id),
    pair_id TEXT NOT NULL REFERENCES pairs(id) ON DELETE CASCADE
);
CREATE INDEX memberships_by_pair ON pair_memberships(pair_id);

CREATE TRIGGER add_owner_membership AFTER INSERT ON pairs
BEGIN
    INSERT INTO pair_memberships VALUES (NEW.owner_id, NEW.id);
END;

CREATE TRIGGER add_peer_membership AFTER UPDATE OF peer_id ON pairs
WHEN OLD.peer_id IS NULL AND NEW.peer_id IS NOT NULL
BEGIN
    INSERT INTO pair_memberships VALUES (NEW.peer_id, NEW.id);
END;

CREATE TABLE shared_events (
    seq INTEGER PRIMARY KEY AUTOINCREMENT,
    pair_id TEXT NOT NULL REFERENCES pairs(id) ON DELETE CASCADE,
    event_id TEXT NOT NULL,
    author_id TEXT NOT NULL REFERENCES accounts(id),
    category INTEGER NOT NULL CHECK (category IN (1, 2, 4)),
    revision INTEGER NOT NULL CHECK (revision > 0),
    anchor INTEGER NOT NULL CHECK (anchor IN (0, 1) AND (category <> 4 OR anchor = 0)),
    nonce TEXT NOT NULL,
    sealed TEXT NOT NULL CHECK (length(sealed) BETWEEN 39 AND 5500),
    created_at INTEGER NOT NULL,
    UNIQUE (pair_id, event_id),
    UNIQUE (pair_id, author_id, nonce)
);
CREATE INDEX shared_events_by_pair ON shared_events(pair_id, seq);
CREATE INDEX shared_event_expiry ON shared_events(created_at);

CREATE TRIGGER revoke_pair AFTER UPDATE OF state ON pairs
WHEN NEW.state = 'revoked' AND OLD.state <> 'revoked'
BEGIN
    DELETE FROM shared_events WHERE pair_id = NEW.id;
    DELETE FROM pair_memberships WHERE pair_id = NEW.id;
END;

CREATE TRIGGER purge_withdrawn_categories AFTER UPDATE OF owner_consent, peer_consent ON pairs
WHEN NEW.state = 'active'
BEGIN
    DELETE FROM shared_events WHERE pair_id = NEW.id
      AND ((NEW.owner_consent & NEW.peer_consent & category) = 0);
END;
