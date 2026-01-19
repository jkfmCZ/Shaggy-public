create table event_type_votes
(
    user_id   bigint                              not null,
    event_id  bigint                              not null,
    option_id bigint                              not null,
    voted_at  timestamp default CURRENT_TIMESTAMP null on update CURRENT_TIMESTAMP,
    primary key (user_id, event_id),
    constraint fk_type_vote_event
        foreign key (event_id) references events (id)
            on update cascade on delete cascade,
    constraint fk_type_vote_option
        foreign key (option_id) references event_vote_options (id)
            on update cascade on delete cascade,
    constraint fk_type_vote_user
        foreign key (user_id) references users (id)
            on update cascade on delete cascade
);

