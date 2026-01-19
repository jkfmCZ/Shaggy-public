create table group_members
(
    user_id     bigint                                             not null,
    group_id    bigint                                             not null,
    role        enum ('admin', 'member') default 'member'          not null,
    joined_at   timestamp                default CURRENT_TIMESTAMP null,
    picture_url text                                               null,
    points      int                      default 0                 null,
    primary key (user_id, group_id),
    constraint fk_group_members_group
        foreign key (group_id) references `groups` (id)
            on update cascade on delete cascade,
    constraint fk_group_members_user
        foreign key (user_id) references users (id)
            on update cascade on delete cascade
);

