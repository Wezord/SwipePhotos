# Lu par Flutter pour les versions publiées.
# Le kit d'annonces ouvre une base Room à chaque démarrage, par son constructeur
# sans argument. Sans cette règle il est retiré et l'application plante à
# l'ouverture, seulement en version publiée.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
