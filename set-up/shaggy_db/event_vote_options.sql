create table event_vote_options
(
    id          bigint auto_increment
        primary key,
    created_at  timestamp default CURRENT_TIMESTAMP null,
    updated_at  timestamp default CURRENT_TIMESTAMP null on update CURRENT_TIMESTAMP,
    deleted_at  timestamp                           null,
    event_id    bigint                              not null,
    title       varchar(255)                        not null,
    description text                                null,
    picture_url text                                null,
    constraint fk_option_event
        foreign key (event_id) references events (id)
            on update cascade on delete cascade
);

create index idx_event_vote_options_deleted_at
    on event_vote_options (deleted_at);

