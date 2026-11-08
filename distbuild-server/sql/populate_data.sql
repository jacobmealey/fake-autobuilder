INSERT INTO maintainer values(0, 'john.doe@example.com', 'John', 'Doe');
INSERT INTO maintainer values(1, 'alice.apple@party.com', 'Alice', 'Apple');
INSERT INTO maintainer VALUES(2, 'dino-slide@bedrock.com', 'Fred', 'Flinstone');
INSERT INTO maintainer VALUES(3, 'nyc-singer@music.org', 'Frank', 'Sinatra');

INSERT INTO package values(0, 'curl', 0);
INSERT INTO package values(1, 'bash', 0);
INSERT INTO package values(2, 'firefox', 0);
INSERT INTO package values(3, 'mario', 0);
INSERT INTO package values(4, 'dbeaver', 0);
INSERT INTO package values(5, 'docker', 0);
INSERT INTO package values(6, 'wget', 0);
INSERT INTO package values(7, 'emacs', 0);
INSERT INTO package values(8, 'sqlite', 0);
INSERT INTO package values(9, 'postgress', 0);
INSERT INTO package values(10, 'mariadb', 0);
INSERT INTO package values(11, 'ssh', 0);
INSERT INTO package values(12, 'nginx', 0);
INSERT INTO package values(13, 'lighttpd', 0);
INSERT INTO package values(14, 'gcc', 0);
INSERT INTO package values(15, 'python3', 0);
INSERT INTO package values(16, 'tcl', 0);

INSERT INTO package_maintainer values(0, 0, '2000-02-01', NULL);
INSERT INTO package_maintainer values(0, 1, '2001-04-13', '2014-09-09');
INSERT INTO package_maintainer values(0, 2, '2005-09-23', NULL);
INSERT INTO package_maintainer values(0, 4, '1989-08-10', '1998-12-31'); -- happy new year
INSERT INTO package_maintainer values(1, 5, '2016-04-30', NULL);
INSERT INTO package_maintainer values(2, 6, '2020-06-04', NULL);
INSERT INTO package_maintainer values(2, 7, '2020-06-04', NULL);
INSERT INTO package_maintainer values(2, 8, '2020-06-05', NULL);
INSERT INTO package_maintainer values(2, 9, '2020-06-07', '2021-03-03');
INSERT INTO package_maintainer values(3, 10, '1997-04-03', null);
INSERT INTO package_maintainer values(3, 11, '1996-03-26', '2008-10-23');
INSERT INTO package_maintainer values(3, 12, '1998-07-08', '2009-11-11');
INSERT INTO package_maintainer values(3, 13, '1999-02-27', '2007-08-13');
INSERT INTO package_maintainer values(1, 14, '2016-04-30', NULL);
INSERT INTO package_maintainer values(1, 15, '2016-04-30', NULL);
INSERT INTO package_maintainer values(1, 16, '2016-04-30', NULL);


INSERT INTO architecture values('aarch64', 64);
INSERT INTO architecture values('arm32', 32);
INSERT INTO architecture values('x86', 32);
INSERT INTO architecture values('x86_64', 64);
INSERT INTO architecture values('riscv64', 64);

insert into packager_arch values(0, "aarch64");
insert into packager_arch values(0, "arm32");
insert into packager_arch values(0, "x86");
insert into packager_arch values(1, "riscv64");
insert into packager_arch values(2, "x86_64");
insert into packager_arch values(2, "arm32");
insert into packager_arch values(3, "x86_64");
insert into packager_arch values(4, "x86_64");
insert into packager_arch values(5, "x86_64");
insert into packager_arch values(6, "x86_64");
insert into packager_arch values(6, "x86");
insert into packager_arch values(6, "aarch64");
insert into packager_arch values(7, "x86_64");
insert into packager_arch values(7, "riscv64");
insert into packager_arch values(7, "aarch64");
insert into packager_arch values(8, "x86_64");
insert into packager_arch values(8, "aarch64");
insert into packager_arch values(9, "x86_64");
insert into packager_arch values(10, "x86_64");
insert into packager_arch values(11, "x86_64");
insert into packager_arch values(12, "x86_64");
insert into packager_arch values(13, "x86_64");
insert into packager_arch values(14, "x86_64");
insert into packager_arch values(15, "x86_64");
insert into packager_arch values(16, "x86_64");
insert into packager_arch values(17, "x86_64");


INSERT INTO builder values(0, 'aarch64_1', 'building@arm.com', 'aarch64');
INSERT INTO builder values(1, 'aarch64_2', 'building@arm.com', 'aarch64');
INSERT INTO builder values(2, 'arm32_1', 'building@arm.com', 'arm32');
INSERT INTO builder values(3, 'arm32_2', 'building@arm.com', 'arm32');
INSERT INTO builder values(4, 'scrapper', 'scrapping@salvage.co', 'x86');
INSERT INTO builder values(5, 'neu-builder-1', 'build@northeastern.edu', 'x86_64');
INSERT INTO builder values(6, 'neu-builder-2', 'build@northeastern.edu', 'x86_64');
INSERT INTO builder values(7, 'neu-builder-3', 'build@northeastern.edu', 'x86_64');
INSERT INTO builder values(8, 'riscv', 'riscv@riscv.org', 'riscv64');


