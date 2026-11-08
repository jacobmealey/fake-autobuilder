(import pq)
(defn hello
  `Evaluates to "Hello!"`
  []
  "Hello!")

(defn main
  [& args]
  (def conn (pq/connect "postgresql://postgress:goat-trip-robot-computer-dead@localhost?dbname=chinook_auto_increment"))
  (pq/exec conn "select * from invoice_id;")
  (print (hello)))
