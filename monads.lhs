Functors

We start with the idea of defining generic functions that map plain unary functions (i.e. functions of type a -> b) over elements within structures, without having to care about the details of how the elements are wrapped every time we deal with a new structure.

A parameterised type with only one type variable (e.g. [a], Maybe a, IO a, Tree a) can be made into an instance of Functor if it can be "unpacked" to its inner type (i.e. a), "mapped" by a unary function, and "repacked" back to its original type while preserving its wrapping structure.

In order to encapsulate the above pattern, the Functor class requires the following class constraint to be implemented:

class Functor f where
  fmap :: (a -> b) -> f a -> f b

Depending on the wrapping structure of the parameterised type, its corresponding fmap implementation should be doing completely different things. For example:

[] means a set of values of the same type, hence fmap should be able to apply the unary function to a set of values:

instance Functor [] where
  -- fmap :: (a -> b) -> [a] -> [b]
  fmap = map

Maybe means the evaluation could fail, hence fmap should be able to apply the unary function to values that may fail:

instance Functor Maybe where
  -- fmap :: (a -> b) -> Maybe a -> Maybe b
  fmap _ Nothing = Nothing
  fmap g (Just x) = Just (g x)

IO means some IO operations are being done under the hood, hence fmap should be able to apply the unary function while doing the same IO operations:

instance Functor IO where
  -- fmap :: (a -> b) -> IO a -> IO b
  fmap g mx = do {x <- mx; return (g x)}

Tree means a data structure with values in its nodes and leaves, hence fmap should be able to apply the unary function to these values while preserving the structure of the tree:

data Tree a = Leaf a | Node a (Tree a) (Tree a)

instance Functor Tree where
  -- fmap :: (a -> b) -> Tree a -> Tree b
  fmap g (Leaf x) = Leaf (g x)
  fmap g (Node x l r) = Node (g x) (fmap g l) (fmap g r)

In addition to providing the definition for fmap, functors are also required to satisfy the functor laws:

fmap id = id
fmap (g . h) = fmap g . fmap h

The first equation states that fmap preserves the identity function. The second equation states that fmap preserves function composition. The functor laws ensure that fmap preserves the wrapping structure of the parameterised type. For example, in the case of [], elements are not added, removed or rearranged by fmap. Thus, although the following instantiation is type correct and allowed by Haskell, it fails to satisfy the functor laws, and is therefore not a functor mathematically:

instance Functor [] where
  -- fmap :: (a -> b) -> f a -> f b
  fmap g [] = []
  fmap g (x:xs) = fmap g xs ++ [g x]

In fact, for any parameterised type in Haskell, there is at most one function fmap that satisfies the required functor laws (i.e. all correct fmap implementations are essentially the same function).

We conclude by noting two key benefits of using functors. Firstly, we now have a function fmap that can be used to process the elements of any structure that is functorial. Secondly, we can define generic functions that can be used with any functor. For example:

> inc :: Functor f => f Int -> f Int
> inc = fmap (+1)

Actually, the core motivation of defining type classes such as Functor is to make the definition of generic functions possible and elegant.

--------

Applicatives

We now generalise the idea of mapping unary functions over structures to allow functions with any number of arguments (i.e. curried functions). Instead of having to manually define a hierarchy of fmapN functions for every structure, we might expect some form of currying can be used to achieve the desired behaviour. Considering the built-in function application mechanism as an operator of type (a -> b) -> a -> b, which supports the idea of currying, we can make a special function application operator that applies to elements wrapped in structures as well:

(<*>) :: f (a -> b) -> f a -> f b

Notice that unlike fmap, which takes a plain unary function as its first argument, the "apply" operator <*> requires the plain unary function to be wrapped in the structure as well. This makes it possible to apply a plain curried function to multiple wrapped arguments by using a sequence of <*> operators, just like how normal function currying uses a sequence of the invisible function application operators:

pure g <*> x1 <*> x2 <*> ... <*> xN

Note that just like the invisible function application operator, the <*> operator is assumed to associate to the left to reduce the number of parenthesis required in currying.

Because g is a plain function, we need the function pure to wrap it into the structure:

pure :: a -> f a

The class of functors that support the pure and (<*>) functions are called applicative functors, or applicatives for short. In order to encapsulate the above pattern, the Applicative class requires the following class constraints to be implemented:

class Functor f => Applicative f where
  pure :: a -> f a
  (<*>) :: f (a -> b) -> f a -> f b

Again, depending on the wrapping structure of the parameterised type, its corresponding pure and (<*>) implementations should be doing completely different things. For example:

[] means a set of values of the same type, hence taking arguments from multiple sets gives the Cartesian product of the sets (i.e. all possible combinations):

instance Applicative [] where
  -- pure :: a -> [a]
  pure x = [x]
  -- (<*>) :: [a -> b] -> [a] -> [b]
  gs <*> xs = [g x | g <- gs, x <- xs]

Maybe means the evaluation could fail, hence taking arguments that could fail propagates the possibility of failure:

instance Applicative Maybe where
  -- pure :: a -> Maybe a
  pure = Just
  -- (<*>) :: Maybe (a -> b) -> Maybe a -> Maybe b
  Nothing <*> _ = Nothing
  (Just g) <*> mx = fmap g mx

IO means some IO operations are being done under the hood, hence taking arguments that perform IO operations sequences these IO operations under the hood:

instance Applicative IO where
  -- pure :: a -> IO a
  pure = return
  -- (<*>) :: IO (a -> b) -> IO a -> IO b
  mg <*> mx = do {g <- mg; x <- mx; return (g x)}

Tree means a data structure with values in its nodes and leaves. Although it is possible to make Tree an instance of Applicative, it is not really intuitive to do so, as applying a tree of functions to a tree of values does not make a lot of sense.

By now we have realised the idea of mapping plain functions over elements within structures. However, considering the Tree example, mapping a structure of functions over elements within structures can be counter-intuitive. Therefore, it is usually more desirable to think about the elements as carrying "effects" instead of wrapped inside structures. In other words, applicative functors can also be viewed as abstracting the idea of applying pure functions to effectful arguments, with the precise form of effects depending on the nature of the underlying functor, such as having many ways to succeed ([]), having the possibility of failure (Maybe), or performing IO operations (IO).

In addition to providing the definitions for pure and (<*>), applicative functors are also required to satisfy the applicative laws:

pure id <*> x = x
pure (g x) = pure g <*> pure x
x <*> pure y = pure (\g -> g y) <*> x
x <*> (y <*> z) = (pure (.) <*> x <*> y) <*> z

The first equation states that pure preserves the identity function. The second equation states that pure preserves function application. The third equation states that when an effectful function is applied to a pure argument, the order in which we evaluate the two components does not matter. The fourth equation states that if we disregard the types that are involved, the operator <*> is associative.

Together, the four laws ensure that every well-typed expression that is built using the function pure and the operator <*> can be rewritten in applicative style, that is the form:

pure g <*> x1 <*> x2 <*> ... <*> xN

In particular, the first two laws allow zero or more consecutive occurrences of pure to be combined into one, the third law moves occurrences of pure to the left, and the fourth law reassociates applications to the left. Just elegant.

Given an instance of Functor and Applicative that is mathematically correct, since there is only one correct definition of fmap, any function defined with nothing but the applicative primitives pure and <*> with the same polymorphic type as fmap must be equal to fmap. Therefore, a correctly defined instance of Functor and Applicative automatically satisfies the following equation:

fmap g x = pure g <*> x

This equation demonstrates how fmap can be defined in terms of the two applicative primitives. Although there is only one mathematically correct way to make any parameterised type into a functor, there may be more than one mathematically correct way to make a parameterised type into an applicative functor. Just like 5 == 1 + 4 == 2 + 3, while fmap is uniquely defined, functions pure and (<*>) can have alternative definitions yet still yields the same function when combined. For example, consider the normal instantiation of List as a functor and an applicative:

> newtype List a = L [a] deriving (Show, Eq)

> instance Functor List where
>   -- fmap :: (a -> b) -> List a -> List b
>   fmap g (L xs) = L (fmap g xs)

> instance Applicative List where
>   -- pure :: a -> List a
>   pure x = L [x]
>   -- (<*>) :: List (a -> b) -> List a -> List b
>   (L gs) <*> (L xs) = L [g x | g <- gs, x <- xs]

However, the library Control.Applicative provides an alternative "zippy" instance for lists, in which the function pure makes an infinite list of copies of its argument, and the operator <*> applies each argument function to the corresponding argument value at the same position, disregarding the unzipped elements:

> newtype ZipList a = Z [a] deriving (Show, Eq)

> instance Functor ZipList where
>   -- fmap :: (a -> b) -> ZipList a -> ZipList b
>   fmap g (Z xs) = Z (fmap g xs)

> instance Applicative ZipList where
>   -- pure :: a -> ZipList a
>   pure x = Z (repeat x)
>   -- (<*>) :: ZipList (a -> b) -> ZipList a -> ZipList b
>   (Z gs) <*> (Z xs) = Z [g x | (g, x) <- zip gs xs]

Notice how the two implementations share the same instantiation of Functor, but make different instantiations of Applicative. Both of them are mathematically correct, in that they satisfy the two functor laws and the four applicative laws. Therefore, both of them also satisfy the equation (fmap g x = pure g <*> x). However, if we modify the above definition of (<*>) for ZipList to reverse the two lists before zipping them up, the definition would still be type correct and allowed by Haskell, but it fails to satisfy the applicative laws, and hence also fails to satisfy the equation (fmap g x = pure g <*> x).

Haskell also provides an infix version of fmap, defined by:

g <$> x = fmap g x

Combining it with the equation (fmap g x = pure g <*> x) gives an alternative formulation of the applicative style:

g <$> x1 <*> x2 <*> ... <*> xN

While this is slightly more concise and often used in practical applications, for expository purposes we prefer the version in which pure is used explicitly, to emphasise the fact that applicative programming is about applying pure functions to effectful arguments.

We conclude by noting two key benefits of using applicatives. Firstly, we now have the functions pure and (<*>) that can be used to apply pure functions to effectful arguments without having to manage the effects manually. For example, consider the following definition of a function that reads a string input of certain length:

getChars :: Int -> IO String
getChars 0 = return []
getChars n = do c <- getChar
                cs <- getChars (n - 1)
                return (c:cs)

Using the applicative machinery, we can avoid the use of do notation and the naming of temporary arguments:

getChars :: Int -> IO String
getChars 0 = return []
getChars n = pure (:) <*> getChar <*> getChars (n - 1)

Secondly, we can define generic functions that can be used with any applicative functor. For example, the standard library provides the sequenceA function, which transforms a list of applicative actions into a single such action that returns a list of result values, and captures a common pattern of applicative programming:

sequenceA :: Applicative f => [f a] -> f [a]
sequenceA [] = pure []
sequenceA (x:xs) = pure (:) <*> x <*> sequenceA xs

Our getChars function can now be defined as:

> getChars :: Int -> IO String
> getChars n = sequenceA (replicate n getChar)

--------

Monads

With applicatives we can apply pure functions to effectful arguments. But what about functions that introduce effects themselves (i.e. the return value is effectful)? We still wish to feed the arguments to the function one by one like what we did in the applicative style, so we can use an operator to deal with the effects introduced by the arguments one at a time, but the form of currying in the applicative style no longer works. Consider an effectful function applied to effectful arguments in applicative style:

g :: a -> b -> c -> f1 d
x1 :: f2 a
x2 :: f2 b
x3 :: f2 c
pure g <*> x1 <*> x2 <*> x3

When partially applied to an effectful argument, the effect carried by that argument gets propagated by the function, so the type of the function becomes:

pure g <*> x1 :: f2 (b -> c -> f1 d)

Further partial applications give:

pure g <*> x1 <*> x2 <*> x3 :: f2 (f1 d)

This is not what we want though: the effect of the arguments and the effect of the function are treated separately and cannot be combined together. In fact, they can even be different kinds of effects! What we want is that the function introduces the same kind of effect as the arguments do, they can be combined into one single effect, and the result of the function can also be chained into the computation. To do that, the operator we introduce must process the effect in each argument, and consider how the effect will be reflected on the final effect of the function (i.e. f d), instead of how the effect will be reflected on the remaining part of the function (i.e. f (b -> c -> f d)). In other words, the thing that gets chained into the operations should no longer be an effectful version of the partially applied function, but the final result of the function with all the effects propagated.

Take the function g above as example, for the first effectful argument of type (f a), the operator requires a function of type (a -> f d), and returns an effectful result of type (f d). Same for the other two effectful arguments of type (f b) and (f c), the operator requires a function of type (b -> f d) and (c -> f d) respectively, and returns an effectful result of type (f d) in both cases. To be able to chain the operators together, we have to nest the operator within lambda expressions. This gives an idea of what the chained-up expression should look like:

m1 >>= (\x1 -> m2 >>= (\x2 -> m3 >>= (\x3 -> g x1 x2 x3)))

A lambda expression is essentially a function, which has higher precedence than the >>= operator, despite the fact that the >>= operator is left-associative. Therefore, the brackets in the above expression can be omitted:

m1 >>= \x1 -> m2 >>= \x2 -> m3 >>= \x3 -> g x1 x2 x3

Notice that we are putting the effectful argument before the operator, and the lambda function after the operator this time, to preserve the order in which the arguments appear and eliminate the need of extra brackets.

We now have a mature design of the >>= operator:

(>>=) :: m a -> (a -> m b) -> m b

This >>= operator is often called "bind", because its second argument binds the evaluated result of the first.

We still need another function that wraps a pure argument into a structure (or "effect"). Of course we can use the function pure, but for historical reasons and the sake of emulating an imperative style in certain scenarios, this function is called "return":

return :: a -> m a

The class of applicatives that support the return and (>>=) functions are called monads. In order to encapsulate the above pattern, the Monad class requires the following class constraints to be implemented:

class Applicative m => Monad m where
  return :: a -> m a
  (>>=) :: m a -> (a -> m b) -> m b
  
  return = pure

There is a default definition for the return function, meaning that return is normally just another name for pure, but can be overridden in instance declarations if desired.

We can now capture the typical pattern of applying an effectful function to effectful arguments with an expression of the following form:

m1 >>= \x1 -> m2 >>= \x2 -> ... mn >>= \xn -> f x1 x2 ... xn

For the sake of a better look, the above expression is often written in separate lines as:

m1 >>= \x1 ->
m2 >>= \x2 ->
...
mn >>= \xn ->
f x1 x2 ... xn

Haskell provides a syntactic sugar, known as the do notation, for expressions of the above form, allowing them to be rewritten in a simpler manner:

do x1 <- m1
   x2 <- m2
   ...
   xn <- mn
   f x1 x2 ... xn

In the do notation, xi <- mi can be abbreviated by mi if its evaluated result xi is not required, in which case the effect to be propagated is the only thing that matters. This is the same as using a wildcard in the lambda expression (\_ -> ...).

Again, depending on the type of effect introduced by the parameterised type, its corresponding return and (>>=) implementations should be doing completely different things. For example:

[] introduces the effect of having many ways to succeed, hence binding each way to succeed to a function that also has many ways to succeed collects all possible ways to succeed, essentially concatenating the resulting lists together:

instance Monad [] where
  -- (>>=) :: [a] -> (a -> [b]) -> [b]
  xs >>= f = [y | x <- xs, y <- f x]

An alternative definition could be:

xs >>= f = concat (map f xs)

For lists, it is interesting to note the similarity between the do notation and the list comprehension notation, in their mutual usage of the "<-" syntax. For example, a function that returns all possible ways of pairing elements from two lists can be defined using list comprehension as:

> pairs1 :: [a] -> [b] -> [(a, b)]
> pairs1 xs ys = [(x, y) | x <- xs, y <- ys]

It can also be defined using the do notation as:

> pairs2 :: [a] -> [b] -> [(a, b)]
> pairs2 xs ys = do x <- xs
>                   y <- ys
>                   return (x, y)

And as a refresher, it can also be defined using the applicative style as:

> pairs3 :: [a] -> [b] -> [(a, b)]
> pairs3 xs ys = pure (\x y -> (x, y)) <*> xs <*> ys

Maybe introduces the effect of potential failure, hence binding something that may fail to a function that may also fail propagates the possibility of failure:

instance Monad Maybe where
  -- (>>=) :: Maybe a -> (a -> Maybe b) -> Maybe b
  Nothing >>= _ = Nothing
  (Just x) >>= f = f x

IO introduces the effect of performing IO operations under the hood, hence binding something that performs IO operations to a function that also performs IO operations sequences these IO operations under the hood. Unlike the other examples above, in this case the definitions for return and (>>=) are built-in to the language, rather than being defined within Haskell itself:

instance Monad IO where
  -- return :: a -> IO a
  return x = ...
  -- (>>=) :: IO a -> (a -> IO b) -> IO b
  mx >>= f = ...

As a final note, although the do notation (i.e. the >>= and lambda combination) is a typical use case of monads, it is also common to use the >>= operator on its own. For example:

words :: String -> [String]
reverse :: [a] -> [a]
["abc", "def ghi", "jkl"] >>= words >>= reverse

Recall that the >>= operator is left-associative, so the expression evaluates to:

["abc","def","ghi","jkl"] >>= reverse

The expression then evaluates to:

"cbafedihglkj"

In addition to providing the definitions for return and (>>=), monads are also required to satisfy the monad laws:

return x >>= f = f x
mx >>= return = mx
(mx >>= f) >>= g = mx >>= (\x -> (f x >>= g))

The first two equations concern the link between return and >>=, and are fairly simple to understand. Together, these two equations state that if we disregard the binding operations involved, return is the identity for the >>= operator. The third equation concerns the link between >>= and itself, and states that if we disregard the binding operations involved, >>= is associative.

We conclude by noting two key benefits of using monads. Firstly, we now have the functions return and (>>=) that can be used to apply effectful functions to effectful arguments without having to manage the effects manually. For example, consider the following type of expressions that are built up from integer values using a division operator:

> data Expr = Val Int | Div Expr Expr

We wish to take account of the possibility of division by zero when evaluating such expressions, so we need a safe version of the division function:

> safediv :: Int -> Int -> Maybe Int
> safediv _ 0 = Nothing
> safediv n m = Just (n `div` m)

We can now define an evaluator function that can be called recursively to safely evaluate such expressions. A naive definition that handles the possibility of failure explicitly would be:

> eval1 :: Expr -> Maybe Int
> eval1 (Val n) = Just n
> eval1 (Div x y) = case eval1 x of
>                     Nothing -> Nothing
>                     Just n -> case eval1 y of
>                                 Nothing -> Nothing
>                                 Just m -> safediv n m

But with our instantiation of Maybe as a Monad, we can utilise the monad mechanism to simplify our definition:

> eval2 :: Expr -> Maybe Int
> eval2 (Val n) = Just n
> eval2 (Div x y) = do n <- eval2 x
>                      m <- eval2 y
>                      safediv n m

Secondly, we can define generic functions that can be used with any monad. A number of such functions are provided in the library Control.Monad. For example, a monadic version of the map function on lists can be defined as follows:

mapM :: Monad m => (a -> m b) -> [a] -> m [b]
mapM _ [] = return []
mapM f (x:xs) = do y <- f x
                   ys <- mapM f xs
                   return (y:ys)

To illustrate how it might be used, consider a function that keeps a character only if it is a digit:

> digitC :: Char -> Maybe Char
> digitC c | elem c "1234567890" = Just c
>          | otherwise = Nothing

A function that keeps a string only if all of its characters are digits can now be simply defined as:

> digitS :: String -> Maybe String
> digitS = mapM digitC

Similarly, a monadic version of the filter function on lists can be defined as follows:

> filterM :: Monad m => (a -> m Bool) -> [a] -> m [a]
> filterM _ [] = return []
> filterM p (x:xs) = do b <- p x
>                       ys <- filterM p xs
>                       return (if b then x:ys else ys)

This provides a particularly concise means of computing the power set of a list, which is given by all possible ways of either including or excluding each element of the list:

> powerset :: [a] -> [[a]]
> powerset = filterM (\x -> [True, False])

As a final example, the Prelude function concat :: [[a]] -> [a] on lists can be generalised to an arbitrary monad as follows:

join :: Monad m => m (m a) -> m a
join mmx = do mx <- mmx
              x <- mx
              return x

This is equivalent to:

join :: Monad m => m (m a) -> m a
join mmx = do mx <- mmx
              mx

Or even simpler:

> join :: Monad m => m (m a) -> m a
> join mmx = mmx >>= id

This function flattens a nested monadic value to a normal monadic value. For example, (join [[1, 2], [3, 4], [5, 6]]) evaluates to ([1, 2, 3, 4, 5, 6]), (join (Just (Just 1))) evaluates to (Just 1), (join (Just Nothing)) evaluates to (Nothing), and (join Nothing) evaluates to (Nothing). In fact, the join function is a crucial part of the mathematical definition of monads in category theory.

It is interesting to note the type of the id function here: by trying to match the type enforced by mmx and >>= (m a -> m b) against the type by its own definition (a -> a), we get the actual type of it here as (m a -> m a). If we think about it, id is not a function that "introduces" some effect based on a pure argument (a -> m b) as we would normally see. Instead, it takes an effectful argument and simply marks whatever effect it has as the final effect that the outer effect should eventually propagate to. Semantically, the id function is letting the >>= operator take care of the merging of the nested effects while preserving the core content. That is the beauty of Haskell: you care about the type and meaning of expressions, and the type system handles the correctness for you automatically.

As a comprehensive example, let us look at a common effect that encapsulates the manipulation of some form of state that can be changed over time, known as the State monad. For simplicity, we assume that the state is just an integer value, but this can be modified as required:

> type State = Int

The most basic form of function on this type is a state transformer, abbreviated as ST, and it should have been of type (State -> State). However, the effect alone is not enough, as we generally wish to return a result value in addition to updating the state. Therefore, we generalise the type of ST to a parameterised type that takes the type of the return value as a parameter:

type ST a = State -> (a, State)

Now, a function that takes a character and returns an integer while manipulating some states would be of type (Char -> ST Int), which abbreviates the curried function type (Char -> State -> (Int, State)). Notice how the effect of manipulating states underneath computations is abstracted into ST.

Given that ST is a parameterised type, it is natural to try and make it into a monad to facilitate the writing of stateful programs. However, types declared using the type mechanism cannot be made into instances of classes. Hence, we first redefine ST using the newtype mechanism, which requires introducing a dummy constructor S:

> newtype ST a = S (State -> (a, State))

It is also convenient to define a special-purpose application function for this type, which simply removes the dummy constructor by supplying an initial state to the state transformer:

> app :: ST a -> State -> (a, State)
> app (S st) s = st s

We can now make ST into a functor:

> instance Functor ST where
>   -- fmap :: (a -> b) -> ST a -> ST b
>   fmap f st = S (\s -> let (x, s') = app st s in (f x, s'))

The fmap function creates a new state transformer of type (ST b) from the existing state transformer st of type (ST a), by applying the function f to the return value of st, while preserving however st manipulates the state s underneath.

We can then make ST into an applicative:

> instance Applicative ST where
>   -- pure :: a -> ST a
>   pure x = S (\s -> (x, s))
>   -- (<*>) :: ST (a -> b) -> ST a -> ST b
>   stf <*> st = S (\s -> let (f, s') = app stf s; (x, s'') = app st s' in (f x, s''))

The pure function creates a new state transformer from a value, by simply returning this value without modifying the underlying state. The (<*>) function creates a new state transformer of type (ST b) from two existing state transformers stf and st of types (ST (a -> b)) and (ST a) respectively, by applying the function f given by stf to the return value of st, while chaining up their state manipulation mechanics underneath.

Finally, we can make ST into a monad:

> instance Monad ST where
>   -- (>>=) :: ST a -> (a -> ST b) -> ST b
>   st >>= f = S (\s -> let (x, s') = app st s in app (f x) s')

The (>>=) function creates a new state transformer of type (ST b) from the existing state transformer st of type (ST a), by applying the function f to the return value of st, creating an intermediate state transformer (f x) of type (ST b), while integrating the state manipulation mechanics of st and (f x) underneath.

As an example of stateful programming, we develop a relabelling function for trees of the following type:

> data Tree a = Leaf a | Node (Tree a) (Tree a)
>               deriving Show

The relabelling function replaces each leaf in a tree with a unique (or "fresh") integer. Without the State monad we would have to carry the next fresh integer as an additional argument explicitly:

relabel :: Tree a -> Int -> (Tree Int, Int)

But now with our State monad, we can simplify the type of the relabelling function by abstracting away the manipulation of states, where the state is the next fresh integer:

relabel :: Tree a -> ST (Tree Int)

A function that returns the current value of the integer state while incrementing it to generate the next fresh integer underneath is essentially a state transformer:

> fresh :: ST Int
> fresh = S (\n -> (n, n + 1))

Using the fact that ST is an applicative, we can now define the relabelling function in applicative style:

> relabelA :: Tree a -> ST (Tree Int)
> relabelA (Leaf _) = Leaf <$> fresh
> relabelA (Node l r) = Node <$> relabelA l <*> relabelA r

And of course, using the fact that ST is also a monad, we can define an equivalent monadic version of the relabelling function using the do notation:

> relabelM :: Tree a -> ST (Tree Int)
> relabelM (Leaf _) = do n <- fresh
>                        return (Leaf n)
> relabelM (Node l r) = do l' <- relabelM l
>                          r' <- relabelM r
>                          return (Node l' r')

When a non-generic function such as the relabelling function can be defined in both applicative and monadic styles, it is largely a matter of taste which definition is preferred.

To use the relabelling function of type (Tree a -> ST (Tree Int)), we first supply it with the original tree of type (Tree a) to get a state transformer of type (ST (Tree Int)), then apply the state transformer to an initial state (say 0), and finally discard the carrying state to keep the resulting tree of type (Tree Int) only:

> relabel :: Tree a -> Tree Int
> relabel t = fst (app (relabelA t) 0)
