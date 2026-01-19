create table event_attendees
(
    user_id     bigint                                                        not null,
    event_id    bigint                                                        not null,
    status      enum ('Yes', 'Maybe', 'No', 'None') default 'None'            not null,
    voted_at    timestamp                           default CURRENT_TIMESTAMP null on update CURRENT_TIMESTAMP,
    picture_url text                                                          null,
    primary key (user_id, event_id),
    constraint fk_attendees_event
        foreign key (event_id) references events (id)
            on update cascade on delete cascade,
    constraint fk_attendees_user
        foreign key (user_id) references users (id)
            on update cascade on delete cascade
);

