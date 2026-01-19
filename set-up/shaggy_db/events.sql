create table events
(
    id                       bigint auto_increment
        primary key,
    created_at               timestamp default CURRENT_TIMESTAMP null,
    updated_at               timestamp default CURRENT_TIMESTAMP null on update CURRENT_TIMESTAMP,
    deleted_at               timestamp                           null,
    title                    varchar(255)                        null,
    description              text                                null,
    date                     datetime                            null,
    location                 varchar(255)                        null,
    image_url                text                                null,
    group_id                 bigint                              not null,
    enable_attendance_voting tinyint(1)                          null,
    enable_event_type_voting tinyint(1)                          null,
    constraint fk_events_group
        foreign key (group_id) references `groups` (id)
            on update cascade on delete cascade
);

create index idx_events_deleted_at
    on events (deleted_at);

