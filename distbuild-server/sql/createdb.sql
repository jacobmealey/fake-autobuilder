-- create database distbuild;
drop table package_maintainer;
drop table package_build;
drop table packager_arch;
drop table maintainer;
drop table package;
drop table build;
drop table architecture;
drop table builder;



create table maintainer (maintainer_id int primary key, email varchar(100), fname varchar(100), lname varchar(100));

-- needs_build is either 0 or 1, 0 for doesn't need build and 1 for does need build
create table package (package_id int primary key, packagae_name varchar(100), needs_build int);

create table builder (builder_id int primary key,
	name varchar(25),
	admin_contact varchar(100),
	architecture varchar(10) references architecture(architecture));


create table architecture (
	architecture varchar(10) primary key,
	bits int);

-- status is one of FAILED, SUCCESS, IN_PROGRESS
-- build_duration is number of seconds it takes to do the builds
create table build (build_id int primary key,
	builder_id int references builder(builder_id),
	build_date date,
	status varchar(10),
	build_duration int);



create table package_build (build_id int references build(build_id), 
	package_id int references package(package_id));

create table packager_arch (package_id int references package(package_id), 
	architecture varchar(10) references architecture(architecture));

create table package_maintainer (maintainer_id int references maintainer(maintainer_id),
	package_id int references package(package_id), maintained_start date, maintained_end date);


