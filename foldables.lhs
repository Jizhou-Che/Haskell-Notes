We start with a refresher for the foldr and foldl functions for lists.

The foldr function encapsulates the following programming pattern of recursion on lists:

f :: [a] -> b
f [] = v
f (x:xs) = x # f xs

This pattern can be seen as the function f folds the list [x0, x1, x2] to the right to apply the operator #:

f [x0, x1, x2] = x0 # (x1 # (x2 # v))

The operator # is essentially a function that takes two arguments, the first one taken from the list hence having the same type as a list element, and the second one being the previously produced return value of f or equivalently (#), hence having the same type as value v as well as the return value of function f and function (#) itself:

f :: [a] -> b
(#) :: a -> b -> b

An operator of this type is naturally right-associative, as x0 # x1 # x2 # v can only be interpreted as x0 # (x1 # (x2 # v)), while producing a type error if interpreted as ((x0 # x1) # x2) # v. An example is the cons operator:

(:) :: a -> [a] -> [a]

Notice how right-associative operators intuitively correspond to tail-recursive functions: elements toward the end of the list are evaluated first.

We now define the foldr function, which takes an operator function o (i.e. (#)), a base case value v, and a list of elements as arguments, and returns an evaluated result:

foldr :: (a -> b -> b) -> b -> [a] -> b
foldr _ v [] = v
foldr o v (x:xs) = o x (foldr o v xs)

The behaviour of foldr can be summarised as:

foldr (#) v [x0, x1, x2] = x0 # (x1 # (x2 # v))

Function f can now be defined by partially applying the foldr function:

f :: [a] -> b
f = foldr (#) v

Some examples:

> prefix :: [a] -> [a] -> [a]
> prefix = foldr (:)

> length1 :: [a] -> Int
> length1 = foldr (\_ n -> 1 + n) 0

> reverse1 :: [a] -> [a]
> reverse1 = foldr (\x xs -> xs ++ [x]) []

The foldl function encapsulates the following programming pattern of recursion on lists:

f :: b -> [a] -> b
f v [] = v
f v (x:xs) = f (v # x) xs

Notice that in the case of foldr, the application of operator # happens after the recursive call, meaning that the second argument of operator # can simply be given by a recursive call to f itself. In the case of foldl, however, because the application of operator # happens before the recursive call, the value v must be carried within the definition of f to become the first argument of operator #. Therefore, it is sometimes more intuitive to see value v as a base case value for foldr, but an accumulator for foldl, although theoretically it can be seen as either one for both foldr and foldl.

Despite the explicit use of v in the definition of function f, it is really function (f v) that operates the list. This pattern can be seen as the function (f v) folds the list [x0, x1, x2] to the left to apply the operator #:

(f v) [x0, x1, x2] = ((v # x0) # x1) # x2

The operator # is essentially a function that takes two arguments, the first one being the accumulated value v or equivalently the previously produced return value of (#), hence having the same type as value v as well as the return value of function (f v) and function (#) itself, and the second one taken from the list hence having the same type as a list element:

(f v) :: [a] -> b
(#) :: b -> a -> b

An operator of this type is naturally left-associative, as v # x0 # x1 # x2 can only be interpreted as ((v # x0) # x1) # x2, while producing a type error if interpreted as v # (x0 # (x1 # x2)). An example is the exponentiation operator:

(^) :: (Num a, Integral b) => a -> b -> a

Notice how left-associative operators intuitively correspond to normal loops: elements toward the head of the list are evaluated first.

We now define the foldl function, which takes an operator function o (i.e. (#)), a base case value v, and a list of elements as arguments, and returns an evaluated result:

foldl :: (b -> a -> b) -> b -> [a] -> b
foldl _ v [] = v
foldl o v (x:xs) = foldl o (o v x) xs

The behaviour of foldl can be summarised as:

foldl (#) v [x0, x1, x2] = ((v # x0) # x1) # x2

Function (f v) can now be defined by partially applying the foldl function:

(f v) :: [a] -> b
(f v) = foldl (#) v

Some examples:

> powerAll :: (Num a, Integral b) => a -> [b] -> a
> powerAll = foldl (^)

> length2 :: [a] -> Int
> length2 = foldl (\n _ -> n + 1) 0

> reverse2 :: [a] -> [a]
> reverse2 = foldl (\xs x -> x:xs) []

It is generally intuitive to see the base case value v as an accumulator, as it operates with elements in the list one by one, either in order or in reverse order, to produce the final result. The need of an accumulator can be the intuition to use foldr or foldl in function definitions.

When trying to decide which one to use, the most important factor to consider is the type of the operator #, whether it is naturally left-associative or right-associative. It may also help intuitively to think about whether we want to loop through the list in order or in reverse order, so we can proactively design our operator to be left-associative or right associative. For example, if we wish to construct a list as the result, the operator is usually right associative as the cons operator is, therefore it is natural to loop through the list in reverse order with foldr:

> map1 :: (a -> b) -> [a] -> [b]
> map1 f = foldr (\x ys -> f x : ys) []

> filter1 :: (a -> Bool) -> [a] -> [a]
> filter1 p = foldr (\x xs -> if p x then x:xs else xs) []

When a function can be defined using either foldr or foldl, the choice of which definition is preferable is usually made on grounds of efficiency and requires careful consideration of the evaluation mechanism underlying Haskell.

We finally remark that foldr and foldl can be defined in terms of each other. The idea is that because the order of traversal is reversed, instead of accumulating directly into an accumulator, we accumulate a function, which is the computation that is eventually applied to the initial accumulator. The definitions are symmetrical:

foldl o v xs = foldr (\x f -> \acc -> f (o acc x)) id xs v
foldr o v xs = foldl (\x f -> \acc -> f (o x acc)) id xs v

Let us take the first one as example and break it down. (foldr (\x f -> \acc -> f (o acc x)) id xs) folds the list to the right to accumulate the computation function that is eventually applied to v, so x is the list element given from right to left, and f is the computation function accumulated to this point, which is simply id initially. (\acc -> f (o acc x)) is therefore the new accumulated computation function, and will become the new f in the next iteration.

Let us now focus on how we construct the new computation function based on x and f. Remember that the computation function is always expecting an actual accumulated value from downstream computations, and should eventually be applied to the initial accumulator v, so it assumes an actual accumulated value acc exists and takes it as an argument. It then constructs the new accumulator (o acc x) and feeds it to the previously accumulated computation function f. Therefore, later arrived list elements will be evaluated first in order to compute the expected accumulator. And because the list elements are arriving in reverse order, the previously "remembered" list elements are actually accumulated in the desired order. The clever trick is that, by creating a stack of lambdas, we let the nature of stacks take care of the reversal for us, essentially deferring evaluations that we are not ready to deal with at the moment and saving them for later.

To illustrate, let us evaluate (foldl o v [x0, x1, x2]), by walking through the accumulation of the computation function (foldr (\x f -> \acc -> f (o acc x)) id [x0, x1, x2]):

With (x = x2, f = id): f' = \acc2 -> id (o acc2 x2) = \acc2 -> o acc2 x2
With (x = x1, f = \acc2 -> o acc2 x2): f' = \acc1 -> (\acc2 -> o acc2 x2) (o acc1 x1) = \acc1 -> o (o acc1 x1) x2
With (x = x0, f = \acc1 -> o (o acc1 x1) x2): f' = \acc0 -> (\acc1 -> o (o acc1 x1) x2) (o acc0 x0) = \acc0 -> o (o (o acc0 x0) x1) x2

Finally, by applying the accumulated computation function to the initial accumulator v, and writing the operator function o in operator form, we get:

o (o (o v x0) x1) x2 = ((v # x0) # x1) # x2

This is exactly the behaviour of (foldl o v [x0, x1, x2]).

--------

Monoids

In one sentence, monoids capture the idea of combining values using an associative operator and an identity element.

In mathematics, a semigroup is a set together with an associative binary operator that combines two elements from the set. In Haskell, the notion of a semigroup is captured by the following built-in class declaration:

class Semigroup m where
  (<>) :: m -> m -> m

That is, for a type (m) to be an instance of the class Semigroup, it must support an operator function (<>).

In mathematics, a monoid is a set together with an associative binary operator that combines two elements from the set, and an identity element for the operator. In other words, a monoid is just a semigroup that additionally supports an identity element. In Haskell, the notion of a monoid is captured by the following built-in class declaration:

class Semigroup m => Monoid m where
  mempty :: m
  
  mappend :: m -> m -> m
  mappend = (<>)
  
  mconcat :: [m] -> m
  mconcat = foldr mappend mempty

That is, for a type (m) to be an instance of the class Monoid, it must be an instance of the class Semigroup and additionally support an identity value mempty. The other two functions have default definitions, one is the operator function mappend, which simply copies the (<>) function from Semigroup, the other is the mconcat function, which combines a set of values [m] by folding the list with mappend and mempty.

As in mathematics, the two primitives in the Monoid class are required to satisfy the following identity and associativity laws:

mempty `mappend` x = x
x `mappend` mempty = x
x `mappend` (y `mappend` z) = (x `mappend` y) `mappend` z

Let us consider some examples of monoids. The simplest one is the list monoid:

instance Semigroup [a] where
  -- (<>) :: [a] -> [a] -> [a]
  (<>) = (++)

instance Monoid [a] where
  -- mempty :: [a]
  mempty = []

That is, mappend combines two lists by concatenating them. The method names mempty and mappend are inspired by this instance, but the choice of names is unfortunate as in general the monoid primitives do not need to correspond to an empty value or provide a means of appending values. All that is required is two primitives that satisfy the monoid laws.

As another example, the type (Maybe a) can also be made into a monoid, provided that the parameter type (a) is a monoid:

instance Monoid a => Semigroup (Maybe a) where
  -- (<>) :: Maybe a -> Maybe a -> Maybe a
  Nothing <> my = my
  mx <> Nothing = mx
  Just x <> Just y = Just (x <> y)

instance Monoid a => Monoid (Maybe a) where
  -- mempty :: Maybe a
  mempty = Nothing

That is, mappend combines two values that may fail, in a manner that if either argument fails then the other argument is returned (which covers the case where the return value fails if both arguments fail), and if both arguments succeed the return value succeeds with the two inner values of type (a) being combined using mappend (which is why the parameter type (a) is required to be an instance of Monoid).

A particular type may give rise to a monoid in a number of different ways. For example, the set of integers can form a monoid with the addition operator and the identity value 0, but can also form a monoid with the multiplication operator and the identity value 1. However, multiple instance declarations of the same type for the same class are not permitted in Haskell, so attempting to declare two separate Monoid Int instances will result in an error. The solution is to introduce special-purpose wrapper types for each of the two instances:

newtype Sum n = Sum n

instance Num n => Semigroup (Sum n) where
  -- (<>) :: Sum a -> Sum a -> Sum a
  Sum x <> Sum y = Sum (x + y)

instance Num n => Monoid (Sum n) where
  -- mempty :: Sum a
  mempty = Sum 0

newtype Product n = Product n

instance Num n => Semigroup (Product n) where
  -- (<>) :: Product a -> Product a -> Product a
  Product x <> Product y = Product (x * y)

instance Num n => Monoid (Product n) where
  -- mempty :: Product a
  mempty = Product 1

Now (mconcat [Sum 2, Sum 3, Sum 4]) evaluates to (Sum 9), and (mconcat [Product 2, Product 3, Product 4]) evaluates to (Product 24).

In a similar manner, the set of booleans can form a monoid with the logical conjunction operator and the identity value True, but can also form a monoid with the logical disjunction operator and the identity value False:

newtype All = All Bool

instance Semigroup All where
  -- (<>) :: All -> All -> All
  All x <> All y = All (x && y)

instance Monoid All where
  -- mempty :: All Bool
  mempty = All True

newtype Any = Any Bool

instance Semigroup Any where
  -- (<>) :: Any -> Any -> Any
  Any x <> Any y = Any (x || y)

instance Monoid Any where
  -- mempty :: Any Bool
  mempty = Any False

Now (mconcat [All True, All True, All True]) evaluates to (All True), and (mconcat [Any False, Any False, Any False]) evaluates to (Any False).

Notice that unlike Sum and Product, who are parameterised in both their type constructors and data constructors to take care of the polymorphic type class Num, All and Any are parameterised only in their data constructors, because Bool is a single type. The (Sum n), (Product n), (All) and (Any) monoid instances are provided in the Data.Monoid library. The library also provides functions that simply remove the data constructors:

getSum :: Sum a -> a
getSum (Sum x) = x

getProduct :: Product a -> a
getProduct (Product x) = x

getAll :: All -> Bool
getAll (All b) = b

getAny :: Any -> Bool
getAny (Any b) = b

--------

Foldables

In simple terms, foldables are data structures that can be folded up using the monoid primitives to give a single value. This means that the type of the values wrapped inside the structure must be an instance of Monoid. In Haskell, this concept is captured by the following class declaration in the library Data.Foldable:

class Foldable t where
  fold :: Monoid a => t a -> a
  foldMap :: Monoid b => (a -> b) -> t a -> b
  foldr :: (a -> b -> b) -> b -> t a -> b
  foldl :: (b -> a -> b) -> b -> t a -> b

The fold function takes a data structure of type (t a) whose elements have type (a), and combines the elements using the monoid primitives for this type to give a single value of type (a). In turn, the foldMap function generalises fold by taking a function of type (a -> b) as an additional argument, which is applied to each element in the structure prior to combining the resulting values using the monoid primitives for the type (b).

The last two functions, foldr and foldl, generalise the higher-order functions for lists we talked above to other data structures. Notice that for these two functions there is no need to have an underlying monoid, as a function to combine two values and a starting value are explicitly supplied as arguments.

As we would expect, the type of lists can be made into an instance of Foldable:

instance Foldable [] where
  -- fold :: Monoid a => [a] -> a
  fold [] = mempty
  fold (x:xs) = x `mappend` fold xs
  
  -- foldMap :: Monoid b => (a -> b) -> [a] -> b
  foldMap _ [] = mempty
  foldMap f (x:xs) = f x `mappend` foldMap f xs
  
  -- foldr :: (a -> b -> b) -> b -> [a] -> b
  foldr _ v [] = v
  foldr f v (x:xs) = f x (foldr f v xs)
  
  -- foldl :: (b -> a -> b) -> b -> [a] -> b
  foldl _ v [] = v
  foldl f v (x:xs) = foldl f (f v x) xs

As an example, using the numeric monoids introduced above, we can now use the foldMap function to calculate the sum and product of a list of numbers: (getSum (foldMap Sum [1..10])) evaluates to 55, and (getProduct (foldMap Product [1..10])) evaluates to 3628800. Remember, data constructors like Sum and Product are just functions.

The type of binary trees with values only in their leaves can also be made into an instance of Foldable:

data Tree a = Leaf a | Node (Tree a) (Tree a)

instance Foldable Tree where
  -- fold :: Monoid a => Tree a -> a
  fold (Leaf x) = x
  fold (Node l r) = fold l `mappend` fold r
  
  -- foldMap :: Monoid b => (a -> b) -> Tree a -> b
  foldMap f (Leaf x) = f x
  foldMap f (Node l r) = foldMap f l `mappend` foldMap f r
  
  -- foldr :: (a -> b -> b) -> b -> Tree a -> b
  foldr f v (Leaf x) = f x v
  foldr f v (Node l r) = foldr f (foldr f v r) l
  
  -- foldl :: (b -> a -> b) -> b -> Tree a -> b
  foldl f v (Leaf x) = f v x
  foldl f v (Node l r) = foldl f (foldl f v l) r

Just like the foldr and foldl functions for lists, the foldr and foldl functions for binary trees ensure that values in the tree are combined right-to-left and left-to-right respectively. Unlike lists, however, there is no need to use the identity element mempty in the definitions of fold and foldMap, because trees of this type are always non-empty.

More generally, the idea of folding up values using a monoid is not specific to data structures such as lists and trees, but can be abstracted to a range of parameterised types such as Maybe.

The full version of the Foldable class also includes a range of other useful functions, including:

null :: t a -> Bool
length :: t a -> Int
elem :: Eq a => a -> t a -> Bool
maximum :: Ord a => t a -> a
minimum :: Ord a => t a -> a
sum :: Num a => t a -> a
product :: Num a => t a -> a
foldr1 :: (a -> a -> a) -> t a -> a
foldl1 :: (a -> a -> a) -> t a -> a
toList :: t a -> [a]

The functions foldr1 and foldl1 are variants of the foldr and foldl functions that have no base case, and thus may only be applied to non-empty structures.

The toList function flattens a data structure to a list, and plays a special role in the declaration of the Foldable class, as it can be used to provide default definitions for most of the other primitives in the class in terms of the corresponding primitives for lists:

foldr f v = foldr f v . toList
foldl f v = foldl f v . toList
foldr1 f = foldr1 f . toList
foldl1 f = foldl1 f . toList
null = null . toList
length = length . toList
elem x = elem x . toList
maximum = maximum . toList
minimum = minimum . toList
sum = sum . toList
product = product . toList

There are three other default definitions that establish important relationships between the primitives fold, foldMap and toList:

fold = foldMap id
foldMap f = foldr (mappend . f) mempty
toList = foldMap (\x -> [x])

That is, fold can be viewed as a special case of foldMap where the identity function is applied to each element prior to combining them. In turn, foldMap can be defined in terms of foldr by applying the function f to each element before they are combined using the monoid primitives. And finally, toList can be defined in terms of foldMap by first transforming each element into a singleton list, and then concatenating the resulting lists using the list monoid.

With the above relationships in mind, the minimal complete definition for an instance of the Foldable class is to define either foldMap or foldr, as all other functions in the class can be derived from either of these two using the default definitions and the instance for lists. As we have already seen with lists and trees, it is often simplest to define the function foldMap.

These functions are provided as methods in the Foldable class, rather than as definitions in the Data.Foldable library. The reason is to allow the default definitions to be overridden if greater efficiency is required, which would not be possible if they were defined as top-level functions.

An important benefit of abstracting out the concept of foldable types is the ability to use the primitives in the Foldable class to define generic functions that can be used with any such type. For example, the following functions that normally operate on lists of logical values are actually generic:

and :: Foldable t => t Bool -> Bool
and = getAll . foldMap All

or :: Foldable t => t Bool -> Bool
or = getAny . foldMap Any

all :: Foldable t => (a -> Bool) -> t a -> Bool
all p = getAll . foldMap (All . p)

any :: Foldable t => (a -> Bool) -> t a -> Bool
any p = getAny . foldMap (Any . p)

Similarly, the function (concat :: [[a]] -> [a]) that concatenates a list of lists is also generic and can work with any foldable type whose elements are lists, by simply folding the elements using the list monoid:

concat :: Foldable t => t [a] -> [a]
concat = fold

As a final example, knowing that the functions sum and length are not specific to lists, a function that calculates the average of a list of integers (average :: [Int] -> Int) defined using those primitives is automatically generic without the need of any modification:

> average :: Foldable t => t Int -> Int
> average ns = sum ns `div` length ns

--------

Traversables

With the idea of foldables established, a natural scenario is to map a function over a foldable data structure. As we have learned, this idea is captured by the notion of a functor:

class Functor f where
  fmap :: (a -> b) -> f a -> f b

This idea can be generalised further, so that the function being mapped over the data structure may introduce some effect. This effect, however, is not necessarily the same kind of effect introduced by the functorial data structure. After the mapping is done, the effect should be merged into a single one, independent of the data structure. As we have learned, merging the same kind of effects in a data structure can be taken care of by using the applicative style:

pure g <*> x1 <*> x2 <*> ... <*> xN

Function g is the whatever function that is used to construct the data structure, for example, (:) for lists and Node for trees. The class declaration for applicatives is given as a refresher:

class Functor f => Applicative f where
  pure :: a -> f a
  (<*>) :: f (a -> b) -> f a -> f b

Knowing that the data structure we are targeting should be both functorial and foldable, and the effect we are introducing with the effectful function should be applicative, what we want is essentially:

traverse :: (Functor t, Foldable t, Applicative f) => (a -> f b) -> t a -> f (t b)

Recall that we made a similar attempt by introducing the idea of monads, specifically the (>>=) function:

class Applicative m => Monad m where
  return :: a -> m a
  (>>=) :: m a -> (a -> m b) -> m b
  
  return = pure

The (>>=) is designed in a manner so that it can be chained up easily, hence taking the effectful function as its second parameter. However, it does not suit our needs, as the effect introduced by the effectful function is the same kind of effect introduced by the monadic data structure, and they are merged together in the end.

The class of types that supports the mapping of an effectful function over a functorial and foldable data structure, essentially a "traversal" through that structure, are called traversable types, or traversables for short. In Haskell, this concept is captured by the following class declaration:

class (Functor t, Foldable t) => Traversable t where
  traverse :: Applicative f => (a -> f b) -> t a -> f (t b)

It is natural to make the type of lists an instance of Traversable:

instance Traversable [] where
  -- traverse :: Applicative f => (a -> f b) -> [a] -> f [b]
  traverse g [] = pure []
  traverse g (x:xs) = pure (:) <*> g x <*> traverse g xs

Similarly for the type of binary trees with values only in their leaves:

instance Traversable Tree where
  -- traverse :: Applicative f => (a -> f b) -> Tree a -> f (Tree b)
  traverse g (Leaf x) = pure Leaf <*> g x
  traverse g (Node l r) = pure Node <*> traverse g l <*> traverse g r

In addition to the traverse primitive, the Traversable class also includes the following extra function and default definition:

sequenceA :: Applicative f => t (f a) -> f (t a)
sequenceA = traverse id

This function transforms a data structure whose elements are applicative actions into a single such action that returns a data structure. The definition states that this can be achieved by traversing the elements of the structure using the identity function, which in this case has type (f a -> f a). The sequencing of actions is taken care of by the applicative nature of the traverse function. This classic technique of using id as the "effectful function" to let the underlying mechanics take care of the merging of effects was also used in the definition of the join function for monads, as we have previously seen.

Conversely, the class declaration also includes a default definition for traverse in terms of sequenceA, which expresses that to traverse a data structure using an effectful function, we can first apply the function to each element using fmap, and then combine all the effects using sequenceA:

-- traverse :: Applicative f => (a -> f b) -> t a -> f (t b)
traverse g = sequenceA . fmap g

Therefore, to declare an instance of the Traversable class, it suffices to define either traverse or sequenceA, as each can be derived from the other using the above defaults. However, as the default for traverse notionally makes two passes over the data structure, one using fmap and one using sequenceA, it is generally preferable to define traverse rather than sequenceA.

Finally, the class also provides special names for the two traversable primitives for the special case when the effect introduced by the effectful function is monadic rather than just applicative, as shown below:

mapM :: Monad m => (a -> m b) -> t a -> m (t b)
mapM = traverse

sequence :: Monad m => t (m a) -> m (t a)
sequence = sequenceA

--------

Remarks

It is important to notice that instances of Semigroup and Monoid are concrete types (m), while instances of Foldable and Traversable are type constructors (t). This reflects the fact that Semigroup and Monoid capture the properties of a set of elements, while Foldable and Traversable capture the properties of data structures. Hence the four type classes have the following kind signatures:

Semigroup :: * -> Constraint
Monoid :: * -> Constraint
Foldable :: (* -> *) -> Constraint
Traversable :: (* -> *) -> Constraint

An "*" in the kind signatures indicates a concrete type, so a singly parameterised type constructor is of kind (* -> *). A "Constraint" at the end of the kind signatures means that the result (Monoid m, Foldable t, etc.) is a type class instead of a concrete type, and can only be used as type constraints before (=>) in type signatures.
