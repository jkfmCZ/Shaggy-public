create table users
(
    id          bigint auto_increment
        primary key,
    created_at  datetime(3)  null,
    deleted_at  datetime(3)  null,
    updated_at  datetime(3)  null,
    google_id   varchar(255) not null,
    email       varchar(255) not null,
    first_name  varchar(255) null,
    name        varchar(255) null,
    last_name   varchar(255) null,
    picture_url text         null,
    constraint email
        unique (email),
    constraint google_id
        unique (google_id)
);

