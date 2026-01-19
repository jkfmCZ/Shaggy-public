create table `groups`
(
    id                 bigint auto_increment
        primary key,
    created_at         timestamp default CURRENT_TIMESTAMP null,
    updated_at         timestamp default CURRENT_TIMESTAMP null on update CURRENT_TIMESTAMP,
    deleted_at         timestamp                           null,
    name               varchar(255)                        not null,
    description        text                                null,
    image_url          text                                null,
    created_by_user_id bigint                              not null,
    constraint fk_groups_created_by_user
        foreign key (created_by_user_id) references users (id)
            on update cascade
);

create index idx_groups_deleted_at
    on `groups` (deleted_at);

