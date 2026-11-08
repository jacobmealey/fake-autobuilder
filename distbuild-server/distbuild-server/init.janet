(import pq)
(defn hello
  `Evaluates to "Hello!"`
  []
  "Hello!")

(defn discover_builders
  `Returns array of builder names`
  [conn]
  (def builders (array/new 100))
  (each builder
      (values
       (pq/all conn "select * from builder b;"))
    (array/push builders { :name (get builder :name)
			  :arch (get builder :architecture)}))
  builders)

(defn main
  [& args]
  (def conn (pq/connect "postgresql://postgres:chinook@localhost?dbname=distbuild"))
  (print "package, needs build")
  (each package 
      (values
       (pq/all conn "select * from package p;"))
    (print (get package :packagae_name) ", " (get package :needs_build)))
  (print "\nBuilders")
  (each builder (discover_builders conn)
    (print (builder :name) " -- " (builder :arch)))
  (print "\nMaintainers")
  (each maintainer
      (values
       (pq/all conn "select * from maintainer;"))
    (print (get maintainer :fname) " " (get maintainer :lname))))

